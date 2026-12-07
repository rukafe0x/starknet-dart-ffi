use serde_json::{Value, json};
use sn_engine::{HttpOptions, Kind, ReadProvider, protocol::*};
use tokio::{
    io::{AsyncBufReadExt, AsyncReadExt, AsyncWriteExt, BufReader},
    net::{TcpListener, TcpStream},
};

async fn request(wire: &mut BufReader<TcpStream>) -> (Vec<String>, Value) {
    let mut headers = Vec::new();
    let mut length = 0;
    loop {
        let mut line = String::new();
        assert!(wire.read_line(&mut line).await.unwrap() > 0);
        if line == "\r\n" {
            break;
        }
        if let Some(size) = line.to_ascii_lowercase().strip_prefix("content-length:") {
            length = size.trim().parse().unwrap();
        }
        headers.push(line);
    }
    let mut body = vec![0; length];
    wire.read_exact(&mut body).await.unwrap();
    (headers, serde_json::from_slice(&body).unwrap())
}

async fn send(wire: &mut BufReader<TcpStream>, id: &Value, result: Value) {
    let body = json!({"jsonrpc":"2.0","id":id,"result":result}).to_string();
    let response = format!(
        "HTTP/1.1 200 OK\r\nContent-Length: {}\r\nContent-Type: application/json\r\n\r\n{body}",
        body.len()
    );
    wire.get_mut().write_all(response.as_bytes()).await.unwrap();
}

fn options(listener: &TcpListener) -> HttpOptions {
    let mut options = HttpOptions::new(format!("http://{}/rpc", listener.local_addr().unwrap()));
    options.allow_local_http = true;
    options
}

#[tokio::test]
async fn read_only_provider_reuses_connections_and_serializes_typed_requests() {
    tokio::time::timeout(std::time::Duration::from_secs(5), async {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let mut options = options(&listener);
        options.headers = vec![("Authorization".to_owned(), "Bearer test-fixture".to_owned())];
        let provider = ReadProvider::open(options).unwrap();
        let server = tokio::spawn(async move {
            let (connection, _) = listener.accept().await.unwrap();
            let mut wire = BufReader::new(connection);
            let (headers, first) = request(&mut wire).await;
            assert!(headers.iter().any(|header| {
                header.eq_ignore_ascii_case("authorization: Bearer test-fixture\r\n")
            }));
            assert_eq!(first["method"], "starknet_blockHashAndNumber");
            send(
                &mut wire,
                &first["id"],
                json!({"block_hash":"0x1","block_number":7}),
            )
            .await;

            let (_, second) = request(&mut wire).await;
            assert_eq!(second["method"], "starknet_getStateUpdate");
            let params = &second["params"];
            assert_eq!(params["block_id"], json!({"block_number":7}));
            assert_eq!(params["contract_addresses"], json!(["0x123"]));
            send(
                &mut wire,
                &second["id"],
                json!({"block_hash":"0x1","old_root":"0x2","new_root":"0x3",
            "state_diff":{"storage_diffs":[],"deprecated_declared_classes":[],"declared_classes":[],
                "deployed_contracts":[],"replaced_classes":[],"nonces":[]}}),
            )
            .await;
        });
        assert_eq!(
            provider.block_hash_and_number().await.unwrap().block_number,
            7
        );
        let result = provider
            .get_state_update(BlockId::Number(7), Some(vec![Felt::from(0x123_u64)]))
            .await
            .unwrap();
        assert!(matches!(result, MaybePreConfirmedStateUpdate::Update(_)));
        provider.close();
        assert_eq!(
            provider.block_number().await.unwrap_err().kind,
            Kind::Closed
        );
        server.await.unwrap();
    })
    .await
    .unwrap();
}

#[tokio::test]
async fn invalid_configuration_and_wrong_version_fail_before_ordinary_reads() {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let mut bad = options(&listener);
    bad.headers = vec![("Authorization".to_owned(), "secret\nvalue".to_owned())];
    let error = ReadProvider::open(bad).unwrap_err();
    assert_eq!(error.kind, Kind::Configuration);
    assert!(!format!("{error:?}").contains("secret"));
    let provider = ReadProvider::open(options(&listener)).unwrap();
    let peer = tokio::spawn(async move {
        let (tcp, _) = listener.accept().await.unwrap();
        let mut wire = BufReader::new(tcp);
        let (_, request) = request(&mut wire).await;
        assert_eq!(request["method"], "starknet_specVersion");
        send(&mut wire, &request["id"], json!("0.9.0")).await;
    });
    assert_eq!(
        provider.require_rpc_0_10_2().await.unwrap_err().kind,
        Kind::Compatibility
    );
    peer.await.unwrap();
}
