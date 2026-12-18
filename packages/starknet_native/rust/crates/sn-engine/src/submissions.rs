use crate::{
    Error, Kind, ReadProvider, Result, RpcDataKind, RpcDataNode, RpcDetails, SubmissionOutcome,
    http, protocol as rpc,
};
use serde::{Deserialize, Serialize, de::DeserializeOwned};
use serde_json::value::RawValue;
use starknet_rust_providers::jsonrpc::JsonRpcMethod;
use std::{
    collections::BTreeMap,
    sync::atomic::{AtomicBool, Ordering},
};
use tokio::time::Instant;

mod declare;
pub mod preparation;
pub use declare::{DeclareV3, SierraClass};

pub(crate) const MAX_WRITE_BYTES: usize = 16 * 1024 * 1024;
const MAX_DETAILS_BYTES: usize = 8 * 1024;
const MAX_MESSAGE_BYTES: usize = 2 * 1024;

/// Common v3 inputs. Each byte sequence represents fixed-width big-endian felts.
pub struct V3Fields {
    pub signature: Vec<u8>,
    pub nonce: Vec<u8>,
    pub resource_bounds: rpc::ResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<u8>,
    pub nonce_data_availability_mode: rpc::DataAvailabilityMode,
    pub fee_data_availability_mode: rpc::DataAvailabilityMode,
}

pub struct InvokeV3 {
    pub common: V3Fields,
    pub sender_address: Vec<u8>,
    pub calldata: Vec<u8>,
    pub account_deployment_data: Vec<u8>,
    pub proof_facts: Option<Vec<u8>>,
    pub proof: Option<String>,
}

pub struct DeployAccountV3 {
    pub common: V3Fields,
    pub class_hash: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<u8>,
}

#[derive(Clone, Copy)]
pub(crate) enum WriteMethod {
    Invoke,
    Declare,
    DeployAccount,
}

impl WriteMethod {
    pub(crate) fn operation(self) -> &'static str {
        match self {
            Self::Invoke => "addInvokeTransaction",
            Self::Declare => "addDeclareTransaction",
            Self::DeployAccount => "addDeployAccountTransaction",
        }
    }

    pub(crate) fn rpc(self) -> JsonRpcMethod {
        match self {
            Self::Invoke => JsonRpcMethod::AddInvokeTransaction,
            Self::Declare => JsonRpcMethod::AddDeclareTransaction,
            Self::DeployAccount => JsonRpcMethod::AddDeployAccountTransaction,
        }
    }

    pub(crate) fn rejects(self, code: i64) -> bool {
        matches!(code, -32700 | -32602..=-32600 | 52..=55 | 58 | 59 | 61 | 64 | 65)
            || matches!(
                (self, code),
                (Self::Invoke, 69)
                    | (Self::Declare, 51 | 56 | 57 | 60 | 62)
                    | (Self::DeployAccount, 28)
            )
    }

    pub(crate) fn valid_result(self, raw: &RawValue) -> bool {
        #[derive(Deserialize)]
        struct ResultFields {
            transaction_hash: String,
            class_hash: Option<String>,
            contract_address: Option<String>,
        }
        let Ok(fields) = serde_json::from_str::<ResultFields>(raw.get()) else {
            return false;
        };
        if !rpc_felt(&fields.transaction_hash) {
            return false;
        }
        match self {
            Self::Invoke => true,
            Self::Declare => fields.class_hash.as_deref().is_some_and(rpc_felt),
            Self::DeployAccount => fields.contract_address.as_deref().is_some_and(rpc_felt),
        }
    }
}

fn rpc_felt(text: &str) -> bool {
    // The upstream hexadecimal parser accepts the modulus, reducing it to zero.
    // Check its canonical representation before acknowledging the response.
    text.len() <= 65
        && text.starts_with("0x")
        && rpc::Felt::from_hex(text)
            .is_ok_and(|value| format!("{value:#x}").eq_ignore_ascii_case(text))
}

impl ReadProvider {
    pub async fn add_invoke_transaction(
        &self,
        tx: InvokeV3,
    ) -> Result<rpc::InvokeTransactionResult> {
        self.submit(WriteMethod::Invoke, move || tx.prepare()).await
    }

    pub async fn add_deploy_account_transaction(
        &self,
        tx: DeployAccountV3,
    ) -> Result<rpc::DeployAccountTransactionResult> {
        self.submit(WriteMethod::DeployAccount, move || tx.prepare())
            .await
    }

    async fn submit<P, R>(
        &self,
        method: WriteMethod,
        prepare: impl FnOnce() -> Result<P> + Send + 'static,
    ) -> Result<R>
    where
        P: Serialize,
        R: DeserializeOwned,
    {
        let op = method.operation();
        let not_sent = |error: Error| error.submission(op, SubmissionOutcome::NotSent, None);
        if self.stop.is_cancelled() {
            return Err(not_sent(Error::new(Kind::Closed, op)));
        }
        let _request = self.try_request_permit().map_err(not_sent)?;
        let write = self
            .write_permits
            .clone()
            .try_acquire_owned()
            .map_err(|_| not_sent(Error::new(Kind::Overflow, op)))?;
        let deadline = Instant::now() + self.request_timeout();
        let sending = AtomicBool::new(false);
        let cancellation = |kind| {
            let outcome = if sending.load(Ordering::Relaxed) {
                SubmissionOutcome::Unknown
            } else {
                SubmissionOutcome::NotSent
            };
            Error::new(kind, op).submission(op, outcome, None)
        };
        let request = async {
            // Keep the permit with the preparation task if the caller times out.
            let (body, _write) = tokio::task::spawn_blocking(move || {
                let body = http::encode_write(method, prepare()?)?;
                Ok::<_, Error>((body, write))
            })
            .await
            .map_err(|_| not_sent(Error::new(Kind::Protocol, op)))?
            .map_err(not_sent)?;
            if self.stop.is_cancelled() {
                return Err(cancellation(Kind::Closed));
            }
            if Instant::now() >= deadline {
                return Err(cancellation(Kind::Deadline));
            }
            sending.store(true, Ordering::Relaxed);
            self.transport.write(method, body).await
        };
        tokio::select! { biased;
            outcome = request => outcome,
            _ = self.stop.cancelled() => Err(cancellation(Kind::Closed)),
            _ = tokio::time::sleep_until(deadline) => Err(cancellation(Kind::Deadline)),
        }
    }
}

impl DeployAccountV3 {
    fn prepare(self) -> Result<rpc::requests::AddDeployAccountTransactionRequest> {
        let op = WriteMethod::DeployAccount.operation();
        let common = self.common;
        check_size(
            op,
            [
                common.signature.len(),
                common.nonce.len(),
                common.paymaster_data.len(),
                self.class_hash.len(),
                self.contract_address_salt.len(),
                self.constructor_calldata.len(),
            ],
        )?;
        Ok(rpc::requests::AddDeployAccountTransactionRequest {
            deploy_account_transaction: rpc::BroadcastedDeployAccountTransactionV3 {
                signature: felts(&common.signature, op)?,
                nonce: felt(&common.nonce, op)?,
                contract_address_salt: felt(&self.contract_address_salt, op)?,
                constructor_calldata: felts(&self.constructor_calldata, op)?,
                class_hash: felt(&self.class_hash, op)?,
                resource_bounds: common.resource_bounds,
                tip: common.tip,
                paymaster_data: felts(&common.paymaster_data, op)?,
                nonce_data_availability_mode: common.nonce_data_availability_mode,
                fee_data_availability_mode: common.fee_data_availability_mode,
                is_query: false,
            },
        })
    }
}

impl InvokeV3 {
    fn prepare(self) -> Result<rpc::requests::AddInvokeTransactionRequest> {
        let op = WriteMethod::Invoke.operation();
        let common = self.common;
        check_size(
            op,
            [
                common.signature.len(),
                common.nonce.len(),
                common.paymaster_data.len(),
                self.sender_address.len(),
                self.calldata.len(),
                self.account_deployment_data.len(),
                self.proof_facts.as_ref().map_or(0, Vec::len),
                self.proof.as_ref().map_or(0, String::len),
            ],
        )?;
        if self
            .proof
            .as_deref()
            .is_some_and(|text| !base64_syntax(text))
        {
            return Err(Error::new(Kind::InvalidParameters, op));
        }
        Ok(rpc::requests::AddInvokeTransactionRequest {
            invoke_transaction: rpc::BroadcastedInvokeTransaction {
                broadcasted_invoke_txn_v3: rpc::BroadcastedInvokeTransactionV3 {
                    sender_address: felt(&self.sender_address, op)?,
                    calldata: felts(&self.calldata, op)?,
                    signature: felts(&common.signature, op)?,
                    nonce: felt(&common.nonce, op)?,
                    resource_bounds: common.resource_bounds,
                    tip: common.tip,
                    paymaster_data: felts(&common.paymaster_data, op)?,
                    account_deployment_data: felts(&self.account_deployment_data, op)?,
                    nonce_data_availability_mode: common.nonce_data_availability_mode,
                    fee_data_availability_mode: common.fee_data_availability_mode,
                    proof_facts: self
                        .proof_facts
                        .as_deref()
                        .map(|data| felts(data, op))
                        .transpose()?,
                    is_query: false,
                },
                proof: self.proof,
            },
        })
    }
}

fn check_size(op: &'static str, lengths: impl IntoIterator<Item = usize>) -> Result<()> {
    let mut remaining = MAX_WRITE_BYTES;
    for len in lengths {
        remaining = remaining
            .checked_sub(len)
            .ok_or_else(|| Error::new(Kind::Overflow, op))?;
    }
    Ok(())
}

pub(crate) fn felt(bytes: &[u8], op: &'static str) -> Result<rpc::Felt> {
    let invalid = || Error::new(Kind::InvalidParameters, op);
    let bytes: &[u8; 32] = bytes.try_into().map_err(|_| invalid())?;
    let value = rpc::Felt::from_bytes_be(bytes);
    if &value.to_bytes_be() != bytes {
        return Err(invalid());
    }
    Ok(value)
}

pub(crate) fn felts(bytes: &[u8], op: &'static str) -> Result<Vec<rpc::Felt>> {
    let (chunks, remaining) = bytes.as_chunks::<32>();
    if !remaining.is_empty() {
        return Err(Error::new(Kind::InvalidParameters, op));
    }
    chunks.iter().map(|bytes| felt(bytes, op)).collect()
}

fn base64_syntax(text: &str) -> bool {
    let unpadded = text.trim_end_matches('=');
    text.len().is_multiple_of(4)
        && text.len() - unpadded.len() <= 2
        && unpadded
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'+' | b'/'))
}

pub(crate) fn rpc_details(
    message: String,
    data: Option<&RawValue>,
    secrets: &[String],
) -> RpcDetails {
    let mut redacted = false;
    let message = safe_text(message, MAX_MESSAGE_BYTES, secrets, &mut redacted);
    let data = data.and_then(|raw| {
        let mut nodes = Vec::new();
        if raw.get().len() <= MAX_DETAILS_BYTES
            && data_nodes(raw, None, 0, &mut nodes, secrets, &mut redacted)
        {
            Some(nodes)
        } else {
            redacted = true;
            None
        }
    });
    RpcDetails {
        message,
        data,
        redacted,
    }
}

const PRIVATE_FIELDS: &[&str] = &[
    "authorization",
    "cookie",
    "api_key",
    "apikey",
    "api-key",
    "private_key",
    "password",
    "secret",
    "credential",
    "token",
    "signature",
    "calldata",
    "paymaster_data",
    "account_deployment_data",
    "contract_class",
    "sierra_program",
    "proof_facts",
    "proof",
    "abi",
    "params",
    "invoke_transaction",
    "declare_transaction",
    "deploy_account_transaction",
];

fn sensitive_key(key: &str) -> bool {
    let key = key.to_ascii_lowercase();
    key.split(['-', '_'])
        .any(|segment| PRIVATE_FIELDS.contains(&segment))
        || PRIVATE_FIELDS.contains(&key.as_str())
}

fn safe_text(mut text: String, limit: usize, secrets: &[String], redacted: &mut bool) -> String {
    let lower = text.to_ascii_lowercase();
    let obvious_secret = [
        "bearer ",
        "http://",
        "https://",
        "private key",
        "authorization:",
    ]
    .iter()
    .any(|marker| lower.contains(marker));
    let packaged_data = PRIVATE_FIELDS.iter().any(|field| {
        lower.contains(&format!("\"{field}\""))
            || lower.contains(&format!("{field}="))
            || lower.contains(&format!("{field}: ["))
    });
    if obvious_secret || packaged_data || secrets.iter().any(|secret| text.contains(secret)) {
        *redacted = true;
        return "[redacted]".into();
    }
    if text.len() > limit {
        *redacted = true;
        text.truncate(text.floor_char_boundary(limit));
    }
    text
}

fn data_nodes(
    raw: &RawValue,
    key: Option<String>,
    depth: usize,
    nodes: &mut Vec<RpcDataNode>,
    secrets: &[String],
    redacted: &mut bool,
) -> bool {
    if depth >= 12 || nodes.len() >= 256 {
        return false;
    }
    use RpcDataKind::*;
    let index = nodes.len();
    let data = raw.get();
    let kind = match data.as_bytes()[0] {
        b'{' => Object,
        b'[' => Array,
        b'"' => String,
        b'n' => Null,
        b't' | b'f' => Bool,
        _ => Number,
    };
    let text = match kind {
        String => {
            let Ok(value) = serde_json::from_str::<std::string::String>(data) else {
                return false;
            };
            Some(safe_text(value, MAX_MESSAGE_BYTES, secrets, redacted))
        }
        Bool => Some(data.to_owned()),
        Number if secrets.iter().any(|secret| data == secret) => {
            *redacted = true;
            return false;
        }
        Number => Some(data.to_owned()),
        _ => None,
    };
    nodes.push(RpcDataNode {
        key,
        kind,
        text,
        children: 0,
    });
    match kind {
        Array => {
            let Ok(items) = serde_json::from_str::<Vec<&RawValue>>(data) else {
                return false;
            };
            nodes[index].children = items.len() as u32;
            items
                .into_iter()
                .all(|item| data_nodes(item, None, depth + 1, nodes, secrets, redacted))
        }
        Object => {
            let Ok(items) = serde_json::from_str::<BTreeMap<std::string::String, &RawValue>>(data)
            else {
                return false;
            };
            for (key, value) in items {
                if sensitive_key(&key) || secrets.iter().any(|secret| key.contains(secret)) {
                    *redacted = true;
                    continue;
                }
                nodes[index].children += 1;
                if !data_nodes(value, Some(key), depth + 1, nodes, secrets, redacted) {
                    return false;
                }
            }
            true
        }
        _ => true,
    }
}
