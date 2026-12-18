use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;
use sn_engine as engine;

#[frb(sync)]
pub fn bridge_version() -> String {
    env!("CARGO_PKG_VERSION").to_owned()
}

#[derive(Clone, Copy, Debug)]
pub enum FaultKind {
    Configuration,
    Closed,
    Deadline,
    Transport,
    Rpc,
    Protocol,
    Overflow,
    Disconnected,
    InvalidParameters,
    Dns,
    Tls,
    Http,
    RateLimited,
    Unsupported,
    Compatibility,
    Decode,
}
#[derive(Clone, Debug)]
pub struct NativeError {
    pub kind: FaultKind,
    pub operation: String,
    pub code: Option<String>,
    pub http_status: Option<u16>,
    pub rpc_message: Option<String>,
    pub trace_status: Option<WireTraceUnavailableStatus>,
    pub transaction_index: Option<u64>,
    pub submission: Option<Box<WireSubmissionFailure>>,
}

#[derive(Clone, Debug)]
pub enum WireSubmissionOutcome {
    NotSent,
    Rejected,
    Unknown,
}

#[derive(Clone, Debug)]
pub struct WireSubmissionFailure {
    pub outcome: WireSubmissionOutcome,
    pub details: Option<WireRpcDetails>,
}

#[derive(Clone)]
pub struct WireRpcDetails {
    pub message: String,
    pub data: Option<Vec<WireRpcDataNode>>,
    pub redacted: bool,
}

impl std::fmt::Debug for WireRpcDetails {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("WireRpcDetails").finish_non_exhaustive()
    }
}

#[derive(Clone)]
pub struct WireRpcDataNode {
    pub key: Option<String>,
    pub kind: WireRpcDataKind,
    pub text: Option<String>,
    pub children: u32,
}

#[derive(Clone)]
pub enum WireRpcDataKind {
    NullValue,
    Boolean,
    Number,
    StringValue,
    ArrayValue,
    ObjectValue,
}
#[derive(Clone, Debug)]
pub enum WireTraceUnavailableStatus {
    Received,
    Rejected,
}
impl From<engine::Error> for NativeError {
    fn from(e: engine::Error) -> Self {
        let kind = match e.kind {
            engine::Kind::Configuration => FaultKind::Configuration,
            engine::Kind::Closed => FaultKind::Closed,
            engine::Kind::Deadline => FaultKind::Deadline,
            engine::Kind::Transport => FaultKind::Transport,
            engine::Kind::Rpc => FaultKind::Rpc,
            engine::Kind::Protocol => FaultKind::Protocol,
            engine::Kind::Overflow => FaultKind::Overflow,
            engine::Kind::Disconnected => FaultKind::Disconnected,
            engine::Kind::InvalidParameters => FaultKind::InvalidParameters,
            engine::Kind::Dns => FaultKind::Dns,
            engine::Kind::Tls => FaultKind::Tls,
            engine::Kind::Http => FaultKind::Http,
            engine::Kind::RateLimited => FaultKind::RateLimited,
            engine::Kind::Unsupported => FaultKind::Unsupported,
            engine::Kind::Compatibility => FaultKind::Compatibility,
            engine::Kind::Decode => FaultKind::Decode,
        };
        Self {
            kind,
            operation: e.operation.to_owned(),
            code: e.code.map(|code| code.to_string()),
            http_status: e.http_status,
            rpc_message: e.rpc_message.map(str::to_owned),
            transaction_index: e.transaction_index,
            trace_status: e.trace_status.map(|status| match status {
                engine::TraceUnavailableStatus::Received => WireTraceUnavailableStatus::Received,
                engine::TraceUnavailableStatus::Rejected => WireTraceUnavailableStatus::Rejected,
            }),
            submission: e.submission.map(|failure| {
                Box::new(WireSubmissionFailure {
                    outcome: match failure.outcome {
                        engine::SubmissionOutcome::NotSent => WireSubmissionOutcome::NotSent,
                        engine::SubmissionOutcome::Rejected => WireSubmissionOutcome::Rejected,
                        engine::SubmissionOutcome::Unknown => WireSubmissionOutcome::Unknown,
                    },
                    details: failure.details.map(|details| WireRpcDetails {
                        message: details.message,
                        redacted: details.redacted,
                        data: details.data.map(|nodes| {
                            nodes
                                .into_iter()
                                .map(|node| WireRpcDataNode {
                                    key: node.key,
                                    text: node.text,
                                    children: node.children,
                                    kind: match node.kind {
                                        engine::RpcDataKind::Null => WireRpcDataKind::NullValue,
                                        engine::RpcDataKind::Bool => WireRpcDataKind::Boolean,
                                        engine::RpcDataKind::Number => WireRpcDataKind::Number,
                                        engine::RpcDataKind::String => WireRpcDataKind::StringValue,
                                        engine::RpcDataKind::Array => WireRpcDataKind::ArrayValue,
                                        engine::RpcDataKind::Object => WireRpcDataKind::ObjectValue,
                                    },
                                })
                                .collect()
                        }),
                    }),
                })
            }),
        }
    }
}

pub struct WireVersion {
    pub major: u64,
    pub minor: u64,
    pub patch: u64,
    pub text: String,
}
pub struct WireHeader {
    pub number: u64,
    pub timestamp: u64,
    pub hash: Vec<u8>,
    pub parent: Vec<u8>,
}
#[derive(Clone, Copy, Debug)]
pub enum SocketState {
    Idle,
    Connecting,
    Connected,
    Disconnecting,
    Disconnected,
}
impl From<engine::State> for SocketState {
    fn from(s: engine::State) -> Self {
        match s {
            engine::State::Idle => Self::Idle,
            engine::State::Connecting => Self::Connecting,
            engine::State::Connected => Self::Connected,
            engine::State::Disconnecting => Self::Disconnecting,
            engine::State::Disconnected => Self::Disconnected,
        }
    }
}

#[frb(opaque)]
pub struct NativeSession {
    inner: engine::Session,
}
impl NativeSession {
    pub async fn open(http: String, ws: String, local: bool) -> Result<NativeSession, NativeError> {
        Ok(Self {
            inner: engine::Session::open(&http, &ws, local)?,
        })
    }
    pub async fn spec_version(&self) -> Result<WireVersion, NativeError> {
        let v = self.inner.spec_version().await?;
        Ok(WireVersion {
            major: v.major,
            minor: v.minor,
            patch: v.patch,
            text: v.to_string(),
        })
    }
    pub async fn chain_id(&self) -> Result<Vec<u8>, NativeError> {
        Ok(self.inner.chain_id().await?.to_vec())
    }
    pub async fn block_number(&self) -> Result<u64, NativeError> {
        Ok(self.inner.block_number().await?)
    }
    pub async fn new_heads(&self) -> Result<NativeHeads, NativeError> {
        Ok(NativeHeads {
            inner: self.inner.new_heads().await?,
        })
    }
    pub async fn observe(&self) -> NativeStates {
        NativeStates {
            states: self.inner.states(),
            stop: tokio::sync::watch::channel(false).0,
        }
    }
    pub async fn disconnect(&self) -> Result<(), NativeError> {
        Ok(self.inner.disconnect().await?)
    }
    pub async fn close(&self) -> Result<(), NativeError> {
        Ok(self.inner.close().await?)
    }
}
#[frb(opaque)]
pub struct NativeHeads {
    inner: engine::Subscription,
}
impl NativeHeads {
    pub async fn next_header(&self) -> Result<Option<WireHeader>, NativeError> {
        Ok(self.inner.next().await?.map(|h| WireHeader {
            number: h.number,
            timestamp: h.timestamp,
            hash: h.hash.to_vec(),
            parent: h.parent.to_vec(),
        }))
    }
    pub async fn cancel(&self) -> Result<(), NativeError> {
        Ok(self.inner.cancel().await?)
    }
}
#[frb(opaque)]
pub struct NativeStates {
    states: tokio::sync::watch::Receiver<engine::State>,
    stop: tokio::sync::watch::Sender<bool>,
}
impl NativeStates {
    pub async fn changes(&self, sink: StreamSink<SocketState>) {
        let mut states = self.states.clone();
        let mut stop = self.stop.subscribe();
        loop {
            if *stop.borrow() || sink.add((*states.borrow_and_update()).into()).is_err() {
                return;
            }
            tokio::select! {
                _=stop.wait_for(|v|*v)=>return,
                result=states.changed()=>if result.is_err(){return}
            }
        }
    }
    pub async fn cancel(&self) {
        self.stop.send_replace(true);
    }
}
