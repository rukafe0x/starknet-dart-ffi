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
}

#[derive(Clone, Debug, thiserror::Error)]
#[error("{operation}: {kind:?}")]
pub struct Error {
    pub kind: Kind,
    pub operation: &'static str,
    pub code: Option<i32>,
}
impl Error {
    pub(crate) fn new(kind: Kind, operation: &'static str) -> Self {
        Self {
            kind,
            operation,
            code: None,
        }
    }
}
pub type Result<T> = std::result::Result<T, Error>;
