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
    pub transaction_index: Option<u64>,
    pub submission: Option<Box<SubmissionFailure>>,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum SubmissionOutcome {
    NotSent,
    Rejected,
    Unknown,
}

#[derive(Clone, Debug)]
pub struct SubmissionFailure {
    pub outcome: SubmissionOutcome,
    pub details: Option<RpcDetails>,
}

#[derive(Clone)]
pub struct RpcDetails {
    pub message: String,
    pub data: Option<Vec<RpcDataNode>>,
    pub redacted: bool,
}

impl std::fmt::Debug for RpcDetails {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("RpcDetails").finish_non_exhaustive()
    }
}

#[derive(Clone)]
pub struct RpcDataNode {
    pub key: Option<String>,
    pub kind: RpcDataKind,
    pub text: Option<String>,
    pub children: u32,
}

#[derive(Clone, Copy)]
pub enum RpcDataKind {
    Null,
    Bool,
    Number,
    String,
    Array,
    Object,
}
#[derive(Clone, Copy, Debug)]
pub enum TraceUnavailableStatus {
    Received,
    Rejected,
}
impl Error {
    pub fn not_sent(kind: Kind, operation: &'static str) -> Self {
        Self::new(kind, operation).submission(operation, SubmissionOutcome::NotSent, None)
    }

    pub fn new(kind: Kind, operation: &'static str) -> Self {
        Self {
            kind,
            operation,
            code: None,
            http_status: None,
            rpc_message: None,
            trace_status: None,
            transaction_index: None,
            submission: None,
        }
    }

    pub(crate) fn submission(
        mut self,
        operation: &'static str,
        outcome: SubmissionOutcome,
        details: Option<RpcDetails>,
    ) -> Self {
        self.operation = operation;
        self.submission = Some(Box::new(SubmissionFailure { outcome, details }));
        self
    }
}
pub type Result<T> = std::result::Result<T, Error>;
