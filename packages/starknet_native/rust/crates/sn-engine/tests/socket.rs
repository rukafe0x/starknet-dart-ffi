#![cfg(feature = "ws")]

use futures_util::{SinkExt, StreamExt};
use serde_json::{Value, json};
use sn_engine::{Kind, Session};
use tokio::{net::TcpListener, sync::oneshot};
use tokio_tungstenite::{accept_async, tungstenite::Message};

#[tokio::test]
async fn overflowing_one_queue_unsubscribes_and_preserves_its_sibling() {
    tokio::time::timeout(std::time::Duration::from_secs(10), exercise())
        .await
        .unwrap();
}

async fn exercise() {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let (overflowed, wait) = oneshot::channel();
    let peer = tokio::spawn(async move {
        let (tcp, _) = listener.accept().await.unwrap();
        let mut ws = accept_async(tcp).await.unwrap();
        let price = json!({"price_in_wei":"0x1","price_in_fri":"0x1"});
        let header = json!({"block_hash":"0x1","parent_hash":"0x0","block_number":1,"new_root":"0x0",
            "timestamp":1,"sequencer_address":"0x0","l1_gas_price":price,"l2_gas_price":price,"l1_data_gas_price":price,
            "l1_da_mode":"BLOB","starknet_version":"0.14.0","event_commitment":"0x0","transaction_commitment":"0x0",
            "receipt_commitment":"0x0","state_diff_commitment":"0x0","event_count":0,"transaction_count":0,"state_diff_length":0});
        for id in ["slow", "fast"] {
            let request: Value =
                serde_json::from_str(ws.next().await.unwrap().unwrap().to_text().unwrap()).unwrap();
            assert_eq!(request["method"], "starknet_subscribeNewHeads");
            ws.send(Message::text(
                json!({"jsonrpc":"2.0","id":request["id"],"result":id}).to_string(),
            ))
            .await
            .unwrap();
        }
        for id in std::iter::repeat_n("slow", 65).chain(["fast"]) {
            ws.send(Message::text(
                json!({"jsonrpc":"2.0","method":"starknet_subscriptionNewHeads",
                "params":{"subscription_id":id,"result":header}})
                .to_string(),
            ))
            .await
            .unwrap();
        }
        let mut signal = Some(overflowed);
        for id in ["slow", "fast"] {
            let request: Value =
                serde_json::from_str(ws.next().await.unwrap().unwrap().to_text().unwrap()).unwrap();
            assert_eq!(request["method"], "starknet_unsubscribe");
            assert_eq!(request["params"]["subscription_id"], id);
            ws.send(Message::text(
                json!({"jsonrpc":"2.0","id":request["id"],"result":true}).to_string(),
            ))
            .await
            .unwrap();
            if let Some(signal) = signal.take() {
                signal.send(()).unwrap();
            }
        }
        assert!(matches!(ws.next().await, Some(Ok(Message::Close(_)))));
    });
    let session = Session::open("http://localhost:1", &format!("ws://{addr}"), true).unwrap();
    let slow = session.new_heads().await.unwrap();
    let fast = session.new_heads().await.unwrap();
    wait.await.unwrap();
    assert_eq!(slow.next().await.unwrap_err().kind, Kind::Overflow);
    assert_eq!(fast.next().await.unwrap().unwrap().number, 1);
    fast.cancel().await.unwrap();
    fast.cancel().await.unwrap();
    session.close().await.unwrap();
    peer.await.unwrap();
}
