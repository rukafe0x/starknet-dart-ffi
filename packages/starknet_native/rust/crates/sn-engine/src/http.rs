use crate::{Error, Kind, Result};
use reqwest::{Client, Url};
use serde::{Serialize, de::DeserializeOwned};
use serde_json::{Value, json};
use starknet_rust_providers::{
    ProviderError, ProviderRequestData,
    jsonrpc::{JsonRpcClientError, JsonRpcMethod, JsonRpcResponse, JsonRpcTransport},
};

/// Reuse upstream method and result codecs while bounding the body before decoding.
#[derive(Debug)]
pub struct Transport {
    pub url: Url,
    pub client: Client,
}
const MAX_BODY: usize = 1024 * 1024;
#[async_trait::async_trait]
impl JsonRpcTransport for Transport {
    type Error = Error;
    async fn send_request<P, R>(
        &self,
        method: JsonRpcMethod,
        params: P,
    ) -> Result<JsonRpcResponse<R>>
    where
        P: Serialize + Send + Sync,
        R: DeserializeOwned + Send,
    {
        let invalid = || Error::new(Kind::Protocol, "http");
        let failed = |e: reqwest::Error| {
            Error::new(
                if e.is_timeout() {
                    Kind::Deadline
                } else {
                    Kind::Transport
                },
                "http",
            )
        };
        let body =
            serde_json::to_vec(&json!({"jsonrpc":"2.0","id":1,"method":method,"params":params}))
                .map_err(|_| invalid())?;
        let mut response = self
            .client
            .post(self.url.clone())
            .header("Content-Type", "application/json")
            .body(body)
            .send()
            .await
            .map_err(failed)?
            .error_for_status()
            .map_err(failed)?;
        if response
            .content_length()
            .is_some_and(|n| n > MAX_BODY as u64)
        {
            return Err(invalid());
        }
        let mut bytes = Vec::new();
        while let Some(chunk) = response.chunk().await.map_err(failed)? {
            if chunk.len() > MAX_BODY - bytes.len() {
                return Err(invalid());
            }
            bytes.extend_from_slice(&chunk);
        }
        let value: Value = serde_json::from_slice(&bytes).map_err(|_| invalid())?;
        if value["jsonrpc"] != "2.0" || value["id"] != 1 {
            return Err(invalid());
        }
        match serde_json::from_value(value).map_err(|_| invalid())? {
            JsonRpcResponse::Error { error, .. } => Err(Error {
                kind: Kind::Rpc,
                operation: "http",
                code: error.code.try_into().ok(),
            }),
            reply => Ok(reply),
        }
    }
    async fn send_requests<R>(&self, requests: R) -> Result<Vec<JsonRpcResponse<Value>>>
    where
        R: AsRef<[ProviderRequestData]> + Send + Sync,
    {
        if requests.as_ref().len() > 32 {
            return Err(Error::new(Kind::Overflow, "http"));
        }
        let mut replies = Vec::with_capacity(requests.as_ref().len());
        for request in requests.as_ref() {
            let method = match request {
                ProviderRequestData::SpecVersion(_) => JsonRpcMethod::SpecVersion,
                ProviderRequestData::ChainId(_) => JsonRpcMethod::ChainId,
                ProviderRequestData::BlockNumber(_) => JsonRpcMethod::BlockNumber,
                _ => return Err(Error::new(Kind::Configuration, "http")),
            };
            replies.push(self.send_request(method, request).await?);
        }
        Ok(replies)
    }
}
pub fn map_error(e: ProviderError, op: &'static str) -> Error {
    match e {
        ProviderError::Other(inner) => {
            if let Some(JsonRpcClientError::TransportError(source)) =
                inner.as_any().downcast_ref::<JsonRpcClientError<Error>>()
            {
                return Error {
                    operation: op,
                    ..source.clone()
                };
            }
            Error::new(Kind::Protocol, op)
        }
        ProviderError::ArrayLengthMismatch => Error::new(Kind::Protocol, op),
        _ => Error::new(Kind::Rpc, op),
    }
}
