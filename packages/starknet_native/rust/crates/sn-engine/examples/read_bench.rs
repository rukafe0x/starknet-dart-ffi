use serde_json::{Value, json, value::RawValue};
use sn_engine::{
    HttpOptions, ReadProvider,
    protocol::{BlockId, MaybePreConfirmedBlockWithTxs, MaybePreConfirmedStateUpdate},
};
use std::{
    future::{Future, ready},
    time::{Duration, Instant},
};

async fn sample<T, E: std::fmt::Debug, F: Future<Output = Result<T, E>>>(
    name: &str,
    run: impl Fn() -> F,
) {
    let mut micros = Vec::with_capacity(20);
    for _ in 0..20 {
        let start = Instant::now();
        std::hint::black_box(run().await.unwrap());
        micros.push(start.elapsed().as_secs_f64() * 1e6);
    }
    micros.sort_by(f64::total_cmp);
    println!(
        "{name} (20): median {:.1} us, p95 {:.1} us",
        micros[10], micros[18]
    );
}

#[tokio::main]
async fn main() {
    let endpoint = std::env::args().nth(1).expect("supply a local RPC URL");
    let url = reqwest::Url::parse(&endpoint).unwrap();
    assert!(matches!(url.host_str(), Some("127.0.0.1" | "[::1]")));
    let mut options = HttpOptions::new(endpoint);
    options.allow_local_http = true;
    let provider = ReadProvider::open(options).unwrap();
    let height = BlockId::Hash(provider.block_hash_and_number().await.unwrap().block_hash);
    sample("Native HTTP block number", || provider.block_number()).await;
    sample("Native block with transactions", || {
        provider.get_block_with_txs(height, None)
    })
    .await;
    sample("Native state update", || {
        provider.get_state_update(height, None)
    })
    .await;
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(10))
        .build()
        .unwrap();
    let block = fixture(
        &client,
        &url,
        "starknet_getBlockWithTxs",
        json!({"block_id":height}),
    )
    .await;
    let state = fixture(
        &client,
        &url,
        "starknet_getStateUpdate",
        json!({"block_id":height}),
    )
    .await;
    sample("Block result deserialization only", || {
        ready(serde_json::from_str::<MaybePreConfirmedBlockWithTxs>(
            block.get(),
        ))
    })
    .await;
    sample("State result deserialization only", || {
        ready(serde_json::from_str::<MaybePreConfirmedStateUpdate>(
            state.get(),
        ))
    })
    .await;
    println!(
        "Captured JSON result sizes: block {} bytes, state {} bytes",
        block.get().len(),
        state.get().len()
    );
    provider.close();
}

async fn fixture(
    client: &reqwest::Client,
    url: &reqwest::Url,
    method: &str,
    params: Value,
) -> Box<RawValue> {
    #[derive(serde::Deserialize)]
    struct Response {
        result: Box<RawValue>,
    }
    let body = json!({"jsonrpc":"2.0","id":1,"method":method,"params":params}).to_string();
    let response = client
        .post(url.clone())
        .header("Content-Type", "application/json")
        .body(body)
        .send()
        .await
        .unwrap()
        .error_for_status()
        .unwrap()
        .bytes()
        .await
        .unwrap();
    serde_json::from_slice::<Response>(&response)
        .unwrap()
        .result
}
