use futures_util::{SinkExt, StreamExt};
use std::time::Duration;
use tokio::net::TcpListener;
use tokio::sync::mpsc;
use tokio_tungstenite::tungstenite::protocol::WebSocketConfig;
use tokio_tungstenite::{accept_async, connect_async_with_config, tungstenite::Message};

#[tokio::test]
async fn a_paused_consumer_hits_a_hard_queue_limit() {
    tokio::time::timeout(Duration::from_secs(5), exercise_slow_consumer())
        .await
        .expect("loopback stream timed out");
}

async fn exercise_slow_consumer() {
    const CAPACITY: usize = 64;
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let url = format!("ws://{}", listener.local_addr().unwrap());
    let peer = tokio::spawn(async move {
        let (tcp, _) = listener.accept().await.unwrap();
        let mut socket = accept_async(tcp).await.unwrap();
        for id in 0..=CAPACITY {
            socket.send(Message::text(id.to_string())).await.unwrap();
        }
        assert!(matches!(socket.next().await, Some(Ok(Message::Close(_)))));
    });
    let config = WebSocketConfig::default()
        .max_message_size(Some(1024 * 1024))
        .max_frame_size(Some(1024 * 1024));
    let (mut socket, _) = connect_async_with_config(url, Some(config), false)
        .await
        .unwrap();
    let (sender, mut receiver) = mpsc::channel(CAPACITY);
    while let Some(message) = socket.next().await {
        match sender.try_send(message.unwrap()) {
            Ok(()) => {}
            Err(mpsc::error::TrySendError::Full(rejected)) => {
                assert_eq!(rejected.into_text().unwrap(), CAPACITY.to_string());
                break;
            }
            Err(mpsc::error::TrySendError::Closed(_)) => panic!("receiver closed early"),
        }
    }
    assert_eq!(receiver.len(), CAPACITY);
    socket.close(None).await.unwrap();
    peer.await.unwrap();
    drop(sender);
    for id in 0..CAPACITY {
        assert_eq!(
            receiver.recv().await.unwrap().into_text().unwrap(),
            id.to_string()
        );
    }
    assert!(receiver.recv().await.is_none());
}
