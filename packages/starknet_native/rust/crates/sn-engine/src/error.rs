#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Kind {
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

#[derive(Clone, Debug, thiserror::Error)]
#[error("{operation}: {kind:?}")]
pub struct Error {
    pub kind: Kind,
    pub operation: &'static str,
    pub code: Option<i64>,
    pub http_status: Option<u16>,
    pub rpc_message: Option<&'static str>,
    pub trace_status: Option<TraceUnavailableStatus>,
}
#[derive(Clone, Copy, Debug)]
pub enum TraceUnavailableStatus {
    Received,
    Rejected,
}
impl Error {
    pub fn new(kind: Kind, operation: &'static str) -> Self {
        Self {
            kind,
            operation,
            code: None,
            http_status: None,
            rpc_message: None,
            trace_status: None,
        }
    }
}
pub type Result<T> = std::result::Result<T, Error>;
