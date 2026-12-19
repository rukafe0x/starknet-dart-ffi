use crate::{api::NativeError, http_api::cpu};
use engine::abi::Abi;
use sn_engine as engine;
use std::sync::Arc;

#[flutter_rust_bridge::frb(opaque)]
pub struct NativeAbi(Arc<Abi>);

pub async fn parse_contract_abi(json: String) -> Result<NativeAbi, NativeError> {
    cpu(move || Ok(NativeAbi(Arc::new(Abi::parse(&json)?)))).await
}

impl NativeAbi {
    pub async fn encode(
        &self,
        function: Option<String>,
        arguments: String,
    ) -> Result<String, NativeError> {
        let abi = self.0.clone();
        cpu(move || Ok(abi.encode(function.as_deref(), &arguments)?)).await
    }

    pub async fn decode(&self, function: String, calldata: Vec<u8>) -> Result<String, NativeError> {
        let abi = self.0.clone();
        cpu(move || Ok(abi.decode(&function, &engine::abi::parse_felts(&calldata)?)?)).await
    }

    pub async fn event(&self, keys: Vec<u8>, data: Vec<u8>) -> Result<String, NativeError> {
        let abi = self.0.clone();
        cpu(move || {
            Ok(abi.event(
                &engine::abi::parse_felts(&keys)?,
                &engine::abi::parse_felts(&data)?,
            )?)
        })
        .await
    }
}

pub async fn typed_data_operation(
    json: String,
    operation: String,
    type_name: Option<String>,
    address: Option<Vec<u8>>,
) -> Result<String, NativeError> {
    cpu(move || {
        Ok(engine::abi::typed_data(
            &json,
            &operation,
            type_name.as_deref(),
            address.as_deref(),
        )?)
    })
    .await
}

pub async fn udc_address(
    class_hash: Vec<u8>,
    salt: Vec<u8>,
    constructor: Vec<u8>,
    account: Option<Vec<u8>>,
    udc: Vec<u8>,
) -> Result<Vec<u8>, NativeError> {
    cpu(move || {
        Ok(engine::abi::udc_address(
            &class_hash,
            &salt,
            &constructor,
            account.as_deref(),
            &udc,
        )?)
    })
    .await
}

pub async fn outside_typed_data(request: String) -> Result<String, NativeError> {
    cpu(move || Ok(engine::abi::outside_typed_data(&request)?)).await
}
