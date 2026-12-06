mod error;
mod http;
mod ws;

pub use error::{Error, Kind, Result};
use reqwest::{Client, Url};
use starknet_rust_providers::{JsonRpcClient, Provider, ProviderError};
use std::{future::Future, net::IpAddr, sync::Arc, time::Duration};
use tokio::sync::Semaphore;
use tokio_util::sync::CancellationToken;
pub use ws::{Header, State, Subscription};

pub(crate) const DEADLINE: Duration = Duration::from_secs(10);

fn endpoint(text: &str, secure: &str, plain: &str, local: bool) -> Result<Url> {
    let invalid = || Error::new(Kind::Configuration, "open");
    if text.len() > 8192 {
        return Err(invalid());
    }
    let url = Url::parse(text).map_err(|_| invalid())?;
    let host = url.host_str().ok_or_else(invalid)?;
    let loopback = host == "localhost"
        || host == "10.0.2.2"
        || host
            .trim_matches(['[', ']'])
            .parse::<IpAddr>()
            .is_ok_and(|ip| ip.is_loopback());
    if !(url.scheme() == secure || (local && loopback && url.scheme() == plain))
        || !url.username().is_empty()
        || url.password().is_some()
        || url.fragment().is_some()
    {
        return Err(invalid());
    }
    Ok(url)
}

pub struct Session {
    http: JsonRpcClient<http::Transport>,
    permits: Semaphore,
    stop: CancellationToken,
    socket: ws::Manager,
}
impl Session {
    pub fn open(http_url: &str, ws_url: &str, local: bool) -> Result<Self> {
        tokio::runtime::Handle::try_current()
            .map_err(|_| Error::new(Kind::Configuration, "runtime"))?;
        let http = endpoint(http_url, "https", "http", local)?;
        let ws = endpoint(ws_url, "wss", "ws", local)?;
        let roots = rustls::RootCertStore {
            roots: webpki_roots::TLS_SERVER_ROOTS.to_vec(),
        };
        let tls = rustls::ClientConfig::builder_with_provider(Arc::new(
            rustls::crypto::aws_lc_rs::default_provider(),
        ))
        .with_safe_default_protocol_versions()
        .map_err(|_| Error::new(Kind::Configuration, "tls"))?
        .with_root_certificates(roots)
        .with_no_client_auth();
        let client = Client::builder()
            .tls_backend_preconfigured(tls.clone())
            .redirect(reqwest::redirect::Policy::none())
            .timeout(DEADLINE)
            .build()
            .map_err(|_| Error::new(Kind::Configuration, "http"))?;
        let stop = CancellationToken::new();
        Ok(Self {
            http: JsonRpcClient::new(http::Transport { url: http, client }),
            socket: ws::Manager::new(ws, Arc::new(tls), stop.clone()),
            stop,
            permits: Semaphore::new(32),
        })
    }

    async fn read<T>(
        &self,
        op: &'static str,
        request: impl Future<Output = std::result::Result<T, ProviderError>>,
    ) -> Result<T> {
        tokio::select! { biased;
            _ = self.stop.cancelled() => Err(Error::new(Kind::Closed,op)),
            outcome = tokio::time::timeout(DEADLINE, async {
                let _permit = self.permits.try_acquire().map_err(|_| Error::new(Kind::Overflow,op))?;
                request.await.map_err(|e|http::map_error(e,op))
            }) => outcome.map_err(|_| Error::new(Kind::Deadline,op))?,
        }
    }
    pub async fn spec_version(&self) -> Result<semver::Version> {
        let text = self.read("specVersion", self.http.spec_version()).await?;
        semver::Version::parse(&text).map_err(|_| Error::new(Kind::Protocol, "specVersion"))
    }
    pub async fn chain_id(&self) -> Result<[u8; 32]> {
        Ok(self
            .read("chainId", self.http.chain_id())
            .await?
            .to_bytes_be())
    }
    pub async fn block_number(&self) -> Result<u64> {
        self.read("blockNumber", self.http.block_number()).await
    }
    pub async fn new_heads(&self) -> Result<Subscription> {
        self.socket.subscribe().await
    }
    pub fn states(&self) -> tokio::sync::watch::Receiver<State> {
        self.socket.state.subscribe()
    }
    pub async fn disconnect(&self) -> Result<()> {
        self.socket.disconnect().await
    }
    pub async fn close(&self) -> Result<()> {
        self.stop.cancel();
        self.socket.disconnect().await
    }
}
impl Drop for Session {
    fn drop(&mut self) {
        self.stop.cancel();
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn cleartext_requires_an_explicit_local_host() {
        for text in [
            "http://example.com",
            "http://user@localhost",
            "http://localhost.example",
        ] {
            assert!(endpoint(text, "https", "http", true).is_err());
        }
        assert!(endpoint("http://127.0.0.1", "https", "http", false).is_err());
        assert!(endpoint("http://[::1]", "https", "http", true).is_ok());
    }
    #[tokio::test]
    async fn unused_session_closes_twice_without_network() {
        let session = Session::open("http://localhost:1", "ws://localhost:1", true).unwrap();
        session.close().await.unwrap();
        session.close().await.unwrap();
        assert_eq!(session.block_number().await.unwrap_err().kind, Kind::Closed);
    }
}
