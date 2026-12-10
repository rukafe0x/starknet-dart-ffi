use super::*;
use rustls::{
    ServerConfig,
    pki_types::{CertificateDer, PrivateKeyDer, pem::PemObject},
};
use std::{
    path::{Path, PathBuf},
    process::Command,
};
use tokio::{
    io::{AsyncBufReadExt, AsyncReadExt, AsyncWriteExt, BufReader},
    net::TcpListener,
};
use tokio_rustls::TlsAcceptor;

struct TestDirectory(PathBuf);
impl Drop for TestDirectory {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn openssl(directory: &Path, arguments: &[&str]) {
    let output = Command::new("openssl")
        .current_dir(directory)
        .args(arguments)
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "OpenSSL test setup failed: {}",
        String::from_utf8_lossy(&output.stderr)
    );
}

#[tokio::test]
async fn verifies_tls_hostname_and_trusted_root() {
    let scratch = TestDirectory(
        std::env::temp_dir().join(format!("starknet-tls-test-{:016x}", rand::random::<u64>())),
    );
    std::fs::create_dir(&scratch.0).unwrap();
    openssl(
        &scratch.0,
        &[
            "req",
            "-x509",
            "-nodes",
            "-newkey",
            "rsa:2048",
            "-days",
            "2",
            "-subj",
            "/CN=Starknet test root",
            "-addext",
            "basicConstraints=critical,CA:TRUE",
            "-keyout",
            "ca.key",
            "-out",
            "ca.pem",
        ],
    );
    openssl(
        &scratch.0,
        &[
            "req",
            "-nodes",
            "-newkey",
            "rsa:2048",
            "-subj",
            "/CN=localhost",
            "-keyout",
            "server.key",
            "-out",
            "server.csr",
        ],
    );
    std::fs::write(scratch.0.join("cert.conf"), "subjectAltName=DNS:localhost\nbasicConstraints=critical,CA:FALSE\nextendedKeyUsage=serverAuth\n").unwrap();
    openssl(
        &scratch.0,
        &[
            "x509",
            "-req",
            "-in",
            "server.csr",
            "-CA",
            "ca.pem",
            "-CAkey",
            "ca.key",
            "-CAcreateserial",
            "-days",
            "2",
            "-extfile",
            "cert.conf",
            "-out",
            "server.pem",
        ],
    );

    let cert = CertificateDer::from_pem_file(scratch.0.join("server.pem")).unwrap();
    let key = PrivateKeyDer::from_pem_file(scratch.0.join("server.key")).unwrap();
    let server = ServerConfig::builder_with_provider(Arc::new(
        rustls::crypto::aws_lc_rs::default_provider(),
    ))
    .with_safe_default_protocol_versions()
    .unwrap()
    .with_no_client_auth()
    .with_single_cert(vec![cert], key)
    .unwrap();
    let acceptor = TlsAcceptor::from(Arc::new(server));

    let ca = CertificateDer::from_pem_file(scratch.0.join("ca.pem")).unwrap();
    let mut roots = rustls::RootCertStore::empty();
    roots.add(ca).unwrap();
    let client_tls = rustls::ClientConfig::builder_with_provider(Arc::new(
        rustls::crypto::aws_lc_rs::default_provider(),
    ))
    .with_safe_default_protocol_versions()
    .unwrap()
    .with_root_certificates(roots)
    .with_no_client_auth();

    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let port = listener.local_addr().unwrap().port();
    let peer = tokio::spawn(async move {
        for valid in [true, false, false] {
            let (connection, _) = listener.accept().await.unwrap();
            match acceptor.accept(connection).await {
                Ok(stream) if valid => {
                    let mut wire = BufReader::new(stream);
                    for (method, body) in [
                        (
                            "starknet_blockNumber",
                            r#"{"jsonrpc":"2.0","id":1,"result":7}"#,
                        ),
                        (
                            "starknet_addInvokeTransaction",
                            r#"{"jsonrpc":"2.0","id":1,"result":{"transaction_hash":"0x8"}}"#,
                        ),
                    ] {
                        let mut size = 0;
                        loop {
                            let mut line = String::new();
                            assert!(wire.read_line(&mut line).await.unwrap() > 0);
                            if line == "\r\n" {
                                break;
                            }
                            if let Some(value) =
                                line.to_ascii_lowercase().strip_prefix("content-length:")
                            {
                                size = value.trim().parse().unwrap();
                            }
                        }
                        let mut request = vec![0; size];
                        wire.read_exact(&mut request).await.unwrap();
                        let request: serde_json::Value = serde_json::from_slice(&request).unwrap();
                        assert_eq!(request["method"], method);
                        wire.get_mut()
                            .write_all(
                                format!(
                                    "HTTP/1.1 200 OK\r\nContent-Length: {}\r\n\r\n{body}",
                                    body.len()
                                )
                                .as_bytes(),
                            )
                            .await
                            .unwrap();
                    }
                }
                Err(_) if !valid => {}
                _ => panic!("unexpected TLS handshake result"),
            }
        }
    });
    let provider = |host| {
        ReadProvider::with_tls(
            HttpOptions::new(format!("https://{host}:{port}/rpc")),
            client_tls.clone(),
            CancellationToken::new(),
        )
        .unwrap()
    };
    let trusted = provider("localhost");
    assert_eq!(trusted.block_number().await.unwrap(), 7);
    let bounds = protocol::ResourceBounds {
        max_amount: 0,
        max_price_per_unit: 0,
    };
    let result = trusted
        .add_invoke_transaction(crate::InvokeV3 {
            common: crate::V3Fields {
                signature: Vec::new(),
                nonce: vec![0; 32],
                resource_bounds: protocol::ResourceBoundsMapping {
                    l1_gas: bounds.clone(),
                    l1_data_gas: bounds.clone(),
                    l2_gas: bounds,
                },
                tip: 0,
                paymaster_data: Vec::new(),
                nonce_data_availability_mode: protocol::DataAvailabilityMode::L1,
                fee_data_availability_mode: protocol::DataAvailabilityMode::L1,
            },
            sender_address: vec![0; 32],
            calldata: Vec::new(),
            account_deployment_data: Vec::new(),
            proof_facts: None,
            proof: None,
        })
        .await
        .unwrap();
    assert_eq!(result.transaction_hash, protocol::Felt::from(8u64));
    assert_eq!(
        provider("127.0.0.1").block_number().await.unwrap_err().kind,
        Kind::Tls
    );
    let untrusted =
        ReadProvider::open(HttpOptions::new(format!("https://localhost:{port}/rpc"))).unwrap();
    assert_eq!(untrusted.block_number().await.unwrap_err().kind, Kind::Tls);
    tokio::time::timeout(Duration::from_secs(2), peer)
        .await
        .unwrap()
        .unwrap();
}
