use crate::{Error, Kind, Result, TraceUnavailableStatus};
use reqwest::{Client, StatusCode, Url, header::RETRY_AFTER};
use serde::{Deserialize, Serialize, de::DeserializeOwned};
use serde_json::Value;
use starknet_rust_providers::{
    ProviderError, ProviderRequestData,
    jsonrpc::{JsonRpcClientError, JsonRpcError, JsonRpcMethod, JsonRpcResponse, JsonRpcTransport},
};
use std::{
    fmt,
    time::{Duration, SystemTime},
};

pub(crate) struct Transport {
    url: Url,
    client: Client,
    max_body: usize,
    max_attempts: u8,
}

impl fmt::Debug for Transport {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("Transport")
            .field("max_body", &self.max_body)
            .field("max_attempts", &self.max_attempts)
            .finish()
    }
}

#[derive(Serialize)]
struct Request<P> {
    jsonrpc: &'static str,
    id: u64,
    method: JsonRpcMethod,
    params: P,
}

#[derive(Deserialize)]
struct Envelope<'a> {
    jsonrpc: &'a str,
    id: u64,
    #[serde(borrow)]
    result: Option<&'a serde_json::value::RawValue>,
    error: Option<JsonRpcError>,
}

impl Transport {
    pub(crate) fn new(url: Url, client: Client, max_body: usize, max_attempts: u8) -> Self {
        Self {
            url,
            client,
            max_body,
            max_attempts,
        }
    }

    async fn response(&self, body: Vec<u8>) -> Result<reqwest::Response> {
        for attempt in 1..=self.max_attempts {
            let (error, retryable, retry_after) = match self
                .client
                .post(self.url.clone())
                .header("Content-Type", "application/json")
                .body(body.clone())
                .send()
                .await
            {
                Ok(response) if response.status().is_success() => return Ok(response),
                Ok(response) => {
                    let status = response.status();
                    let error = Error {
                        http_status: Some(status.as_u16()),
                        ..Error::new(
                            if status == StatusCode::TOO_MANY_REQUESTS {
                                Kind::RateLimited
                            } else {
                                Kind::Http
                            },
                            "http",
                        )
                    };
                    let retryable = matches!(status.as_u16(), 429 | 502 | 503 | 504);
                    let retry_after = response
                        .headers()
                        .get(RETRY_AFTER)
                        .and_then(|value| value.to_str().ok())
                        .and_then(parse_retry_after);
                    (error, retryable, retry_after)
                }
                Err(source) => {
                    let error = transport_error(&source);
                    let retryable = error.kind == Kind::Transport && source.is_connect();
                    (error, retryable, None)
                }
            };
            if !retryable || attempt == self.max_attempts {
                return Err(error);
            }
            tracing::debug!(attempt, kind = ?error.kind, status = ?error.http_status, "Retrying read-only Starknet request");
            tokio::time::sleep(retry_after.unwrap_or_else(|| {
                let backoff = 50 * (1_u64 << (attempt - 1));
                Duration::from_millis(backoff + rand::random_range(0..=backoff / 2))
            }))
            .await;
        }
        unreachable!("HTTP options reject zero attempts")
    }
}

fn parse_retry_after(text: &str) -> Option<Duration> {
    text.parse::<u64>()
        .ok()
        .map(Duration::from_secs)
        .or_else(|| {
            let when = httpdate::parse_http_date(text).ok()?;
            Some(when.duration_since(SystemTime::now()).unwrap_or_default())
        })
        // The maximum supported request deadline is shorter than this upper bound.
        // Clamp extreme headers to a representable timer while preserving timeout.
        .map(|delay| delay.min(Duration::from_secs(301)))
}

fn transport_error(source: &reqwest::Error) -> Error {
    let mut cause = std::error::Error::source(source);
    while let Some(error) = cause {
        if error.is::<rustls::Error>() {
            return Error::new(Kind::Tls, "http");
        }
        if error.to_string().starts_with("dns error") {
            return Error::new(Kind::Dns, "http");
        }
        // std::io::Error::source can skip its wrapped error. Follow the
        // concrete value so TLS errors survive nested connector wrappers.
        cause = error
            .downcast_ref::<std::io::Error>()
            .and_then(std::io::Error::get_ref)
            .map(|inner| inner as &dyn std::error::Error)
            .or_else(|| error.source());
    }
    Error::new(
        if source.is_timeout() {
            Kind::Deadline
        } else {
            Kind::Transport
        },
        "http",
    )
}

fn remote_error(error: JsonRpcError) -> Error {
    let (kind, message) = match error.code {
        -32601 => (Kind::Unsupported, "Method not found"),
        -32602 => (Kind::InvalidParameters, "Invalid params"),
        10 => (Kind::Rpc, "No trace available for transaction"),
        20 => (Kind::Rpc, "Contract not found"),
        21 => (
            Kind::Rpc,
            "Requested entry point does not exist in the contract",
        ),
        24 => (Kind::Rpc, "Block not found"),
        27 => (Kind::Rpc, "Invalid transaction index in a block"),
        28 => (Kind::Rpc, "Class hash not found"),
        29 => (Kind::Rpc, "Transaction hash not found"),
        31 => (Kind::Rpc, "Requested page size is too big"),
        32 => (Kind::Rpc, "There are no blocks"),
        33 => (
            Kind::Rpc,
            "The supplied continuation token is invalid or unknown",
        ),
        34 => (Kind::Rpc, "Too many keys provided in a filter"),
        40 => (Kind::Rpc, "Contract error"),
        41 => (Kind::Rpc, "Transaction execution error"),
        42 => (Kind::Rpc, "Storage proof unavailable for this block"),
        _ => (Kind::Rpc, "JSON-RPC request failed"),
    };
    let trace_status = if error.code == 10 {
        error
            .data
            .as_ref()
            .and_then(|data| match data["status"].as_str() {
                Some("RECEIVED") => Some(TraceUnavailableStatus::Received),
                Some("REJECTED") => Some(TraceUnavailableStatus::Rejected),
                _ => None,
            })
    } else {
        None
    };
    // Peer text and arbitrary data may echo headers or sensitive parameters.
    Error {
        code: Some(error.code),
        rpc_message: Some(message),
        trace_status,
        ..Error::new(kind, "http")
    }
}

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
        let body = serde_json::to_vec(&Request {
            jsonrpc: "2.0",
            id: 1,
            method,
            params,
        })
        .map_err(|_| invalid())?;
        let mut response = self.response(body).await?;
        if response
            .content_length()
            .is_some_and(|n| n > self.max_body as u64)
        {
            return Err(invalid());
        }
        let mut bytes = Vec::new();
        while let Some(chunk) = response
            .chunk()
            .await
            .map_err(|error| transport_error(&error))?
        {
            if chunk.len() > self.max_body - bytes.len() {
                return Err(invalid());
            }
            bytes.extend_from_slice(&chunk);
        }
        let envelope: Envelope<'_> = serde_json::from_slice(&bytes).map_err(|_| invalid())?;
        if envelope.jsonrpc != "2.0" || envelope.id != 1 {
            return Err(invalid());
        }
        match (envelope.result, envelope.error) {
            (Some(result), None) => {
                let result = serde_json::from_str(result.get())
                    .map_err(|_| Error::new(Kind::Decode, "http"))?;
                Ok(JsonRpcResponse::Success {
                    id: Some(envelope.id),
                    result,
                })
            }
            (None, Some(error)) => Err(remote_error(error)),
            _ => Err(invalid()),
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

pub(crate) fn map_error(error: ProviderError, operation: &'static str) -> Error {
    match error {
        ProviderError::Other(inner) => {
            if let Some(JsonRpcClientError::TransportError(source)) =
                inner.as_any().downcast_ref::<JsonRpcClientError<Error>>()
            {
                return Error {
                    operation,
                    ..source.clone()
                };
            }
            Error::new(Kind::Protocol, operation)
        }
        ProviderError::ArrayLengthMismatch => Error::new(Kind::Protocol, operation),
        _ => Error::new(Kind::Rpc, operation),
    }
}
