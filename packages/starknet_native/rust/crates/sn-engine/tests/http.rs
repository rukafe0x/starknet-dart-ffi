#![cfg(feature = "ws")]

use sn_engine::{Kind, Session};
use std::{sync::Arc, time::Duration};
use tokio::{
    io::{AsyncReadExt, AsyncWriteExt},
    net::TcpListener,
    sync::oneshot,
};

fn session(listener: &TcpListener) -> Session {
    Session::open(
        &format!("http://{}/rpc", listener.local_addr().unwrap()),
        "ws://localhost:1",
        true,
    )
    .unwrap()
}

#[tokio::test]
async fn closing_a_session_cancels_an_inflight_read() {
    let server = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let client = Arc::new(session(&server));
    let (seen, started) = oneshot::channel();
    let peer = tokio::spawn(async move {
        let (mut tcp, _) = server.accept().await.unwrap();
        let mut request = [0; 1024];
        assert!(tcp.read(&mut request).await.unwrap() > 0);
        seen.send(()).unwrap();
        std::future::pending::<()>().await;
    });
    let call = tokio::spawn({
        let client = client.clone();
        async move { client.block_number().await }
    });
    tokio::time::timeout(Duration::from_secs(3), started)
        .await
        .unwrap()
        .unwrap();
    client.close().await.unwrap();
    let error = tokio::time::timeout(Duration::from_secs(1), call)
        .await
        .unwrap()
        .unwrap()
        .unwrap_err();
    assert_eq!(error.kind, Kind::Closed);
    peer.abort();
    let _ = peer.await;
}

#[tokio::test]
async fn untrusted_bodies_are_bounded_and_rpc_errors_are_sanitized() {
    let body =
        r#"{"jsonrpc":"2.0","id":1,"error":{"code":-32000,"message":"sensitive remote detail"}}"#;
    for (length, kind, code) in [
        (2_000_000, Kind::Protocol, None),
        (body.len(), Kind::Rpc, Some(-32000)),
    ] {
        let server = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let client = session(&server);
        let peer = tokio::spawn(async move {
            let (mut tcp, _) = server.accept().await.unwrap();
            assert!(tcp.read(&mut [0; 1024]).await.unwrap() > 0);
            let response = format!(
                "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: {length}\r\nConnection: close\r\n\r\n{body}"
            );
            tcp.write_all(response.as_bytes()).await.unwrap();
        });
        let error = client.spec_version().await.unwrap_err();
        assert_eq!(
            (error.kind, error.operation, error.code),
            (kind, "specVersion", code)
        );
        assert!(!error.to_string().contains("sensitive"));
        client.close().await.unwrap();
        peer.await.unwrap();
    }
}
