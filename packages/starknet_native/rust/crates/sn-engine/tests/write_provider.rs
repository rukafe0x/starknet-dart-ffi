use serde_json::{Value, json};
use sn_engine::{
    HttpOptions, InvokeV3, Kind, ReadProvider, RpcDataKind, SubmissionOutcome, V3Fields,
    protocol as rpc,
};
use std::time::Duration;
use tokio::{
    io::{AsyncBufReadExt, AsyncReadExt, AsyncWriteExt, BufReader},
    net::{TcpListener, TcpStream},
    time::timeout,
};

fn invoke() -> InvokeV3 {
    let max = rpc::Felt::MAX.to_bytes_be();
    let bounds = rpc::ResourceBounds {
        max_amount: u64::MAX,
        max_price_per_unit: u128::MAX,
    };
    InvokeV3 {
        common: V3Fields {
            signature: [max, [0; 32], max].concat(),
            nonce: rpc::Felt::ONE.to_bytes_be().to_vec(),
            resource_bounds: rpc::ResourceBoundsMapping {
                l1_gas: bounds.clone(),
                l1_data_gas: bounds.clone(),
                l2_gas: bounds,
            },
            tip: u64::MAX,
            paymaster_data: vec![],
            nonce_data_availability_mode: rpc::DataAvailabilityMode::L1,
            fee_data_availability_mode: rpc::DataAvailabilityMode::L2,
        },
        sender_address: rpc::Felt::TWO.to_bytes_be().to_vec(),
        calldata: max.to_vec(),
        account_deployment_data: vec![],
        proof_facts: Some(vec![]),
        proof: Some("AAEC".into()),
    }
}

async fn pair() -> (TcpListener, ReadProvider) {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let mut options = HttpOptions::new(format!(
        "http://{}/rpc?key=querysecret",
        listener.local_addr().unwrap()
    ));
    options.allow_local_http = true;
    options.max_attempts = 3;
    options.headers = vec![("authorization".into(), "Bearer testcredential".into())];
    (listener, ReadProvider::open(options).unwrap())
}

async fn headers(stream: &mut BufReader<TcpStream>) -> usize {
    let mut length = None;
    loop {
        let mut line = String::new();
        assert_ne!(stream.read_line(&mut line).await.unwrap(), 0);
        if line == "\r\n" {
            return length.unwrap();
        }
        if let Some(value) = line.to_ascii_lowercase().strip_prefix("content-length:") {
            length = Some(value.trim().parse().unwrap());
        }
    }
}

async fn request(stream: &mut BufReader<TcpStream>) -> Value {
    let length = headers(stream).await;
    let mut data = vec![0; length];
    stream.read_exact(&mut data).await.unwrap();
    serde_json::from_slice(&data).unwrap()
}

async fn reply(stream: &mut BufReader<TcpStream>, status: &str, data: &str, extra: &str) {
    stream
        .get_mut()
        .write_all(
            format!(
                "HTTP/1.1 {status}\r\nContent-Length: {}\r\n{extra}\r\n{data}",
                data.len()
            )
            .as_bytes(),
        )
        .await
        .unwrap();
}

async fn no_new_socket(listener: &TcpListener) {
    assert!(
        timeout(Duration::from_millis(170), listener.accept())
            .await
            .is_err()
    );
}

#[tokio::test]
async fn invoke_reuses_read_connection_and_preserves_exact_v3_fields() {
    let (listener, provider) = pair().await;
    let server = tokio::spawn(async move {
        let mut conn = BufReader::new(listener.accept().await.unwrap().0);
        assert_eq!(request(&mut conn).await["method"], "starknet_blockNumber");
        reply(
            &mut conn,
            "200 OK",
            r#"{"jsonrpc":"2.0","id":1,"result":4}"#,
            "",
        )
        .await;
        let write = request(&mut conn).await;
        let max = format!("{:#x}", rpc::Felt::MAX);
        let bounds = json!({"max_amount":"0xffffffffffffffff","max_price_per_unit":"0xffffffffffffffffffffffffffffffff"});
        assert_eq!(
            write,
            json!({
                "jsonrpc":"2.0","id":1,"method":"starknet_addInvokeTransaction",
                "params":{"invoke_transaction":{
                    "type":"INVOKE","version":"0x3","sender_address":"0x2","calldata":[max],
                    "signature":[max,"0x0",max],"nonce":"0x1",
                    "resource_bounds":{"l1_gas":bounds,"l1_data_gas":bounds,"l2_gas":bounds},
                    "tip":"0xffffffffffffffff","paymaster_data":[],"account_deployment_data":[],
                    "nonce_data_availability_mode":"L1","fee_data_availability_mode":"L2",
                    "proof_facts":[],"proof":"AAEC"
                }}
            })
        );
        reply(
            &mut conn,
            "200 OK",
            r#"{"jsonrpc":"2.0","id":1,"result":{"transaction_hash":"0x123"}}"#,
            "",
        )
        .await;
    });
    assert_eq!(provider.block_number().await.unwrap(), 4);
    assert_eq!(
        provider
            .add_invoke_transaction(invoke())
            .await
            .unwrap()
            .transaction_hash,
        rpc::Felt::from(0x123u64)
    );
    server.await.unwrap();
}

#[tokio::test]
async fn write_gateway_redirect_and_socket_interruptions_are_never_replayed() {
    for status in [
        "429 Too Many Requests",
        "502 Bad Gateway",
        "503 Service Unavailable",
        "504 Gateway Timeout",
        "307 Temporary Redirect",
        "drop",
        "partial",
    ] {
        let (listener, provider) = pair().await;
        let redirect = format!(
            "Location: http://{}/rpc\r\n",
            listener.local_addr().unwrap()
        );
        let server = tokio::spawn(async move {
            let mut conn = BufReader::new(listener.accept().await.unwrap().0);
            assert_eq!(request(&mut conn).await["method"], "starknet_blockNumber");
            reply(
                &mut conn,
                "200 OK",
                r#"{"jsonrpc":"2.0","id":1,"result":4}"#,
                "",
            )
            .await;
            if status == "partial" {
                assert!(headers(&mut conn).await > 5000);
                assert_eq!(conn.read_u8().await.unwrap(), b'{');
            } else {
                assert_eq!(
                    request(&mut conn).await["method"],
                    "starknet_addInvokeTransaction"
                );
                if status != "drop" {
                    reply(
                        &mut conn,
                        status,
                        "",
                        &format!("Retry-After: 0\r\nConnection: close\r\n{redirect}"),
                    )
                    .await;
                }
            }
            drop(conn);
            no_new_socket(&listener).await;
        });
        let mut transaction = invoke();
        assert_eq!(provider.block_number().await.unwrap(), 4);
        if status == "partial" {
            transaction.calldata = rpc::Felt::MAX.to_bytes_be().repeat(32 * 1024);
        }
        let error = provider
            .add_invoke_transaction(transaction)
            .await
            .unwrap_err();
        assert_eq!(
            error.submission.unwrap().outcome,
            SubmissionOutcome::Unknown,
            "{status}"
        );
        server.await.unwrap();
    }
}

#[tokio::test]
async fn oversized_input_is_rejected_without_a_socket_request() {
    let (listener, provider) = pair().await;
    let mut tx = invoke();
    tx.calldata.resize(16 * 1024 * 1024, 0);
    let error = provider.add_invoke_transaction(tx).await.unwrap_err();
    assert_eq!(error.kind, Kind::Overflow);
    assert_eq!(
        error.submission.unwrap().outcome,
        SubmissionOutcome::NotSent
    );
    no_new_socket(&listener).await;
}

#[tokio::test]
async fn known_and_unknown_errors_preserve_bounded_diagnostics() {
    let (listener, provider) = pair().await;
    let server = tokio::spawn(async move {
        let mut conn = BufReader::new(listener.accept().await.unwrap().0);
        request(&mut conn).await;
        reply(&mut conn, "200 OK", r#"{"jsonrpc":"2.0","id":1,"error":{"code":59,"message":"Duplicate transaction","data":null}}"#, "").await;
        request(&mut conn).await;
        reply(&mut conn, "200 OK", r#"{"jsonrpc":"2.0","id":1,"error":{"code":-9223372036854775808,"message":"testcredential","data":{"numbers":[18446744073709551616123,-2.5e-33],"authorization":"Bearer testcredential","detail":"querysecret","reason":"unrecognized failure"}}}"#, "").await;
    });
    let first = provider.add_invoke_transaction(invoke()).await.unwrap_err();
    assert_eq!(first.code, Some(59));
    let first = first.submission.unwrap();
    assert_eq!(first.outcome, SubmissionOutcome::Rejected);
    assert!(matches!(
        first.details.unwrap().data.unwrap()[0].kind,
        RpcDataKind::Null
    ));
    let second = provider.add_invoke_transaction(invoke()).await.unwrap_err();
    assert_eq!(second.code, Some(i64::MIN));
    assert!(!format!("{second:?}").contains("unrecognized failure"));
    let second = second.submission.unwrap();
    assert_eq!(second.outcome, SubmissionOutcome::Unknown);
    let details = second.details.unwrap();
    assert!(details.redacted);
    assert_eq!(details.message, "[redacted]");
    let nodes = details.data.unwrap();
    assert!(
        !nodes
            .iter()
            .any(|node| node.key.as_deref() == Some("authorization"))
    );
    assert!(
        nodes
            .iter()
            .any(|node| node.text.as_deref() == Some("18446744073709551616123"))
    );
    assert!(
        nodes
            .iter()
            .any(|node| node.text.as_deref() == Some("-2.5e-33"))
    );
    server.await.unwrap();
}

#[tokio::test]
async fn preflight_and_disposal_keep_submission_outcomes_distinct() {
    let (listener, provider) = pair().await;
    let mut bad = invoke();
    bad.common.signature.push(9);
    assert_eq!(
        provider
            .add_invoke_transaction(bad)
            .await
            .unwrap_err()
            .submission
            .unwrap()
            .outcome,
        SubmissionOutcome::NotSent
    );
    no_new_socket(&listener).await;
    let pending = provider.add_invoke_transaction(invoke());
    let interrupt = async {
        let mut conn = BufReader::new(listener.accept().await.unwrap().0);
        request(&mut conn).await;
        provider.close();
    };
    let (result, ()) = tokio::join!(pending, interrupt);
    let error = result.unwrap_err();
    assert_eq!(error.kind, Kind::Closed);
    assert_eq!(
        error.submission.unwrap().outcome,
        SubmissionOutcome::Unknown
    );
    assert_eq!(
        provider
            .add_invoke_transaction(invoke())
            .await
            .unwrap_err()
            .submission
            .unwrap()
            .outcome,
        SubmissionOutcome::NotSent
    );
}

#[tokio::test]
async fn responses_without_a_valid_acknowledgement_are_ambiguous() {
    for response in [
        r#"{"jsonrpc":"2.0","id":2,"result":{"transaction_hash":"0x2"}}"#,
        r#"{"jsonrpc":"2.0","id":1,"result":{"transaction_hash":"0x2"},"error":null}"#,
        r#"{"jsonrpc":"2.0","id":1,"result":{}}"#,
        r#"{"jsonrpc":"2.0","id":1,"result":{"transaction_hash":"0x800000000000011000000000000000000000000000000000000000000000001"}}"#,
    ] {
        let (listener, provider) = pair().await;
        let server = tokio::spawn(async move {
            let mut conn = BufReader::new(listener.accept().await.unwrap().0);
            request(&mut conn).await;
            reply(&mut conn, "200 OK", response, "").await;
        });
        let error = provider.add_invoke_transaction(invoke()).await.unwrap_err();
        assert_eq!(
            error.submission.unwrap().outcome,
            SubmissionOutcome::Unknown
        );
        server.await.unwrap();
    }
}
