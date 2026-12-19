pub mod abi;
pub mod accounts;
pub mod crypto;
mod error;
mod http;
pub mod nonce;
mod provider;
mod reads;
mod submissions;
pub use submissions::preparation;
#[cfg(feature = "ws")]
mod ws;

pub use error::{
    Error, Kind, Result, RpcDataKind, RpcDataNode, RpcDetails, SubmissionFailure,
    SubmissionOutcome, TraceUnavailableStatus,
};
pub use provider::{HttpOptions, ReadProvider, protocol};
use reqwest::Url;
use std::{net::IpAddr, sync::Arc, time::Duration};
pub use submissions::{DeclareV3, DeployAccountV3, InvokeV3, SierraClass, V3Fields};
#[cfg(feature = "ws")]
use tokio_util::sync::CancellationToken;
#[cfg(feature = "ws")]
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

fn tls_config() -> Result<rustls::ClientConfig> {
    let roots = rustls::RootCertStore {
        roots: webpki_roots::TLS_SERVER_ROOTS.to_vec(),
    };
    Ok(rustls::ClientConfig::builder_with_provider(Arc::new(
        rustls::crypto::aws_lc_rs::default_provider(),
    ))
    .with_safe_default_protocol_versions()
    .map_err(|_| Error::new(Kind::Configuration, "tls"))?
    .with_root_certificates(roots)
    .with_no_client_auth())
}

#[cfg(feature = "ws")]
pub struct Session {
    http: ReadProvider,
    socket: ws::Manager,
}

#[cfg(feature = "ws")]
impl Session {
    pub fn open(http_url: &str, ws_url: &str, local: bool) -> Result<Self> {
        let tls = tls_config()?;
        let ws = endpoint(ws_url, "wss", "ws", local)?;
        let stop = CancellationToken::new();
        let mut options = HttpOptions::new(http_url.to_owned());
        options.allow_local_http = local;
        options.max_response_bytes = 1024 * 1024;
        Ok(Self {
            http: ReadProvider::with_tls(options, tls.clone(), stop.clone())?,
            socket: ws::Manager::new(ws, Arc::new(tls), stop),
        })
    }

    pub async fn spec_version(&self) -> Result<semver::Version> {
        self.http.spec_version().await
    }
    pub async fn chain_id(&self) -> Result<[u8; 32]> {
        self.http.chain_id().await
    }
    pub async fn block_number(&self) -> Result<u64> {
        self.http.block_number().await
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
        self.http.close();
        self.socket.disconnect().await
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
    #[cfg(feature = "ws")]
    #[tokio::test]
    async fn unused_session_closes_twice_without_network() {
        let session = Session::open("http://localhost:1", "ws://localhost:1", true).unwrap();
        session.close().await.unwrap();
        session.close().await.unwrap();
        assert_eq!(session.block_number().await.unwrap_err().kind, Kind::Closed);
    }
}
