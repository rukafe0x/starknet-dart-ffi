use crate::{api::NativeError, http_api::WireFunctionCall};
use flutter_rust_bridge::frb;
use sn_engine::accounts;

pub async fn oz_ownership_digest(
    address: Vec<u8>,
    current: Vec<u8>,
) -> Result<Vec<u8>, NativeError> {
    Ok(accounts::ownership_digest(&address, &current)?)
}

pub async fn oz_rotation(key: Vec<u8>, acceptance: Vec<u8>) -> Result<Vec<Vec<u8>>, NativeError> {
    Ok(accounts::rotation(&key, &acceptance)?)
}

pub async fn oz_constructor(key: Vec<u8>) -> Result<Vec<u8>, NativeError> {
    Ok(accounts::constructor(&key)?)
}

#[frb(sync)]
pub fn oz_signature(bytes: Vec<u8>) -> Result<Vec<Vec<u8>>, NativeError> {
    Ok(accounts::signature(&bytes)?)
}

pub async fn oz_execute(calls: Vec<WireFunctionCall>) -> Result<Vec<u8>, NativeError> {
    Ok(accounts::execute(
        calls
            .into_iter()
            .map(|call| accounts::Call {
                address: call.address,
                selector: call.selector,
                calldata: call.calldata,
            })
            .collect(),
    )?)
}
