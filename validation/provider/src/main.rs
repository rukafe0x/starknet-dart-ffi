use serde_json::json;
use starknet_rust_core::types::{ConfirmedBlockId, Felt};
use starknet_rust_providers::{JsonRpcClient, Provider, Url, jsonrpc::HttpTransport};
use starknet_rust_tokio_tungstenite::{NewHeadsSubscription, NewHeadsUpdate, TungsteniteStream};
use std::{error::Error, time::Duration};

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    tokio::time::timeout(Duration::from_secs(30), qualify()).await?
}

async fn qualify() -> Result<(), Box<dyn Error>> {
    let endpoint = Url::parse(
        &std::env::args()
            .nth(1)
            .ok_or("expected a local Devnet URL")?,
    )?;
    if !matches!(
        endpoint.host_str(),
        Some("127.0.0.1" | "localhost" | "[::1]")
    ) {
        return Err("the fixture requires loopback Devnet".into());
    }
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(10))
        .build()?;
    let provider = JsonRpcClient::new(HttpTransport::new_with_client(
        endpoint.clone(),
        client.clone(),
    ));
    let (version, chain, before) = tokio::try_join!(
        provider.spec_version(),
        provider.chain_id(),
        provider.block_number()
    )?;
    assert_eq!(version, "0.10.2");
    let mut ws = endpoint.clone();
    ws.set_scheme("ws").map_err(|_| "invalid WS URL")?;
    ws.set_path("/ws");
    let connection = TungsteniteStream::connect(ws.as_str(), Duration::from_secs(5)).await?;
    let mut first = connection
        .subscribe_new_heads(ConfirmedBlockId::Latest)
        .await?;
    let mut second = connection
        .subscribe_new_heads(ConfirmedBlockId::Latest)
        .await?;
    let hash = create_block(&client, &endpoint).await?;
    check_header(&mut first, before + 1, hash).await?;
    check_header(&mut second, before + 1, hash).await?;
    first.unsubscribe().await?;
    let hash = create_block(&client, &endpoint).await?;
    check_header(&mut second, before + 2, hash).await?;
    second.unsubscribe().await?;
    connection.close().await?;
    assert_eq!(provider.block_number().await?, before + 2);
    println!(
        "RPC {version}, chain {chain:#x}, two headers, both unsubscribes and socket close passed"
    );
    Ok(())
}

async fn create_block(client: &reqwest::Client, endpoint: &Url) -> Result<Felt, Box<dyn Error>> {
    let reply: serde_json::Value = client
        .post(endpoint.clone())
        .json(&json!({"jsonrpc":"2.0","id":1,"method":"devnet_createBlock","params":{}}))
        .send()
        .await?
        .error_for_status()?
        .json()
        .await?;
    let hash = reply["result"]["block_hash"]
        .as_str()
        .ok_or("expected created block hash")?;
    Ok(Felt::from_hex(hash)?)
}

async fn check_header(
    sub: &mut NewHeadsSubscription,
    height: u64,
    hash: Felt,
) -> Result<(), Box<dyn Error>> {
    loop {
        match sub.recv().await? {
            NewHeadsUpdate::NewHeader(header) if header.block_number < height => continue,
            NewHeadsUpdate::NewHeader(header)
                if header.block_number == height && header.block_hash == hash =>
            {
                return Ok(());
            }
            _ => return Err("unexpected header or reorganization".into()),
        }
    }
}
