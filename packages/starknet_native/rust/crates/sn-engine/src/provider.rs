use crate::{DEADLINE, Error, Kind, Result, endpoint, http, tls_config};
use reqwest::{
    Client,
    header::{HeaderMap, HeaderName, HeaderValue},
};
use starknet_rust_providers::{JsonRpcClient, Provider, ProviderError};
use std::{fmt, future::Future, sync::Arc, time::Duration};
use tokio::sync::Semaphore;
use tokio_util::sync::CancellationToken;

pub use starknet_rust_core::types as protocol;

#[cfg(all(test, target_os = "linux"))]
mod tls_tests;

pub struct HttpOptions {
    pub endpoint: String,
    pub allow_local_http: bool,
    pub request_timeout: Duration,
    pub connect_timeout: Duration,
    pub max_response_bytes: usize,
    pub max_attempts: u8,
    pub headers: Vec<(String, String)>,
    pub user_agent: String,
}
impl HttpOptions {
    pub fn new(endpoint: String) -> Self {
        Self {
            endpoint,
            allow_local_http: false,
            request_timeout: DEADLINE,
            connect_timeout: Duration::from_secs(5),
            max_response_bytes: 16 * 1024 * 1024,
            max_attempts: 1,
            headers: Vec::new(),
            user_agent: format!("starknet-dart-ffi/{}", env!("CARGO_PKG_VERSION")),
        }
    }
}

pub struct ReadProvider {
    pub(crate) client: JsonRpcClient<Arc<http::Transport>>,
    pub(crate) transport: Arc<http::Transport>,
    timeout: Duration,
    permits: Semaphore,
    pub(crate) write_permits: Arc<Semaphore>,
    pub(crate) stop: CancellationToken,
}

impl fmt::Debug for ReadProvider {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("ReadProvider")
            .field("closed", &self.stop.is_cancelled())
            .finish()
    }
}

impl ReadProvider {
    pub fn open(options: HttpOptions) -> Result<Self> {
        Self::with_tls(options, tls_config()?, CancellationToken::new())
    }

    pub(crate) fn with_tls(
        options: HttpOptions,
        tls: rustls::ClientConfig,
        stop: CancellationToken,
    ) -> Result<Self> {
        let invalid = || Error::new(Kind::Configuration, "open");
        tokio::runtime::Handle::try_current().map_err(|_| invalid())?;
        let url = endpoint(&options.endpoint, "https", "http", options.allow_local_http)?;
        if options.request_timeout.is_zero()
            || options.request_timeout > Duration::from_secs(300)
            || options.connect_timeout.is_zero()
            || options.connect_timeout > options.request_timeout
            || !(1..=5).contains(&options.max_attempts)
            || !(1..=64 * 1024 * 1024).contains(&options.max_response_bytes)
            || options.headers.len() > 32
            || options.user_agent.len() > 512
        {
            return Err(invalid());
        }
        let mut headers = HeaderMap::new();
        let mut secrets = Vec::new();
        for (name, value) in options.headers {
            let name = HeaderName::from_bytes(name.as_bytes()).map_err(|_| invalid())?;
            if matches!(
                name.as_str(),
                "host"
                    | "content-length"
                    | "content-type"
                    | "transfer-encoding"
                    | "connection"
                    | "user-agent"
                    | "proxy-authorization"
            ) || value.len() > 8192
                || headers.contains_key(&name)
            {
                return Err(invalid());
            }
            let mut value = HeaderValue::from_str(&value).map_err(|_| invalid())?;
            // Even custom names can carry credentials.
            value.set_sensitive(true);
            if let Ok(text) = value.to_str()
                && !text.is_empty()
            {
                secrets.push(text.to_owned());
                if let Some((_, credential)) = text.split_once(' ')
                    && !credential.trim().is_empty()
                {
                    secrets.push(credential.trim().to_owned());
                }
            }
            headers.insert(name, value);
        }
        let client = Client::builder()
            .tls_backend_preconfigured(tls)
            .redirect(reqwest::redirect::Policy::none())
            .retry(reqwest::retry::never())
            .connect_timeout(options.connect_timeout)
            .default_headers(headers)
            .user_agent(options.user_agent)
            .build()
            .map_err(|_| invalid())?;
        let transport = Arc::new(http::Transport::new(
            url,
            client,
            options.max_response_bytes,
            options.max_attempts,
            secrets,
        ));
        Ok(Self {
            client: JsonRpcClient::new(transport.clone()),
            transport,
            timeout: options.request_timeout,
            permits: Semaphore::new(32),
            write_permits: Arc::new(Semaphore::new(2)),
            stop,
        })
    }

    pub(crate) fn try_request_permit(&self) -> Result<tokio::sync::SemaphorePermit<'_>> {
        self.permits
            .try_acquire()
            .map_err(|_| Error::new(Kind::Overflow, "http"))
    }

    pub(crate) fn request_timeout(&self) -> Duration {
        self.timeout
    }

    pub(crate) async fn guarded<T>(
        &self,
        op: &'static str,
        request: impl Future<Output = Result<T>>,
    ) -> Result<T> {
        tokio::select! { biased;
            _ = self.stop.cancelled() => Err(Error::new(Kind::Closed, op)),
            outcome = tokio::time::timeout(self.timeout, async {
                let _permit = self.try_request_permit().map_err(|error| Error { operation: op, ..error })?;
                request.await
            }) => outcome.map_err(|_| Error::new(Kind::Deadline, op))?,
        }
    }

    pub(crate) async fn read<T>(
        &self,
        op: &'static str,
        request: impl Future<Output = std::result::Result<T, ProviderError>>,
    ) -> Result<T> {
        self.guarded(op, async {
            request.await.map_err(|error| http::map_error(error, op))
        })
        .await
    }

    pub async fn spec_version(&self) -> Result<semver::Version> {
        let text = self.read("specVersion", self.client.spec_version()).await?;
        semver::Version::parse(&text).map_err(|_| Error::new(Kind::Protocol, "specVersion"))
    }
    pub async fn chain_id(&self) -> Result<[u8; 32]> {
        Ok(self
            .read("chainId", self.client.chain_id())
            .await?
            .to_bytes_be())
    }
    pub async fn block_number(&self) -> Result<u64> {
        self.read("blockNumber", self.client.block_number()).await
    }
    pub async fn require_rpc_0_10_2(&self) -> Result<()> {
        if self.spec_version().await? != semver::Version::new(0, 10, 2) {
            return Err(Error::new(Kind::Compatibility, "specVersion"));
        }
        Ok(())
    }
    pub fn close(&self) {
        self.stop.cancel();
    }
}

impl Drop for ReadProvider {
    fn drop(&mut self) {
        self.close();
    }
}
