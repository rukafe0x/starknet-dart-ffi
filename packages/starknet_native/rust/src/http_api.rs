use crate::{
    api::{NativeError, WireVersion},
    rpc_models::*,
};
use flutter_rust_bridge::frb;
use sn_engine::{self as engine, protocol as rpc};
use std::time::Duration;

pub struct WireHttpHeader {
    pub name: String,
    pub value: String,
}
pub struct WireHttpOptions {
    pub endpoint: String,
    pub allow_local_http: bool,
    pub request_timeout_ms: u32,
    pub connect_timeout_ms: u32,
    pub max_response_bytes: u32,
    pub max_attempts: u8,
    pub headers: Vec<WireHttpHeader>,
    pub user_agent: String,
    pub verify_version: bool,
}
pub enum WireBlockKind {
    Latest,
    L1Accepted,
    PreConfirmed,
    Number,
    Hash,
}
pub struct WireBlockId {
    pub kind: WireBlockKind,
    pub number: Option<u64>,
    pub hash: Option<Vec<u8>>,
}
pub struct WireFunctionCall {
    pub address: Vec<u8>,
    pub selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
}
pub struct WireEventQuery {
    pub from_block: Option<WireBlockId>,
    pub to_block: Option<WireBlockId>,
    pub addresses: Option<Vec<Vec<u8>>>,
    pub keys: Option<Vec<Vec<Vec<u8>>>>,
    pub continuation_token: Option<String>,
    pub chunk_size: u32,
}
pub struct WireProofStorageKeys {
    pub address: Vec<u8>,
    pub keys: Vec<Vec<u8>>,
}

pub struct WireV3Fields {
    pub signature: Vec<u8>,
    pub nonce: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<u8>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
}

pub struct WireInvokeV3 {
    pub common: WireV3Fields,
    pub sender_address: Vec<u8>,
    pub calldata: Vec<u8>,
    pub account_deployment_data: Vec<u8>,
    pub proof_facts: Option<Vec<u8>>,
    pub proof: Option<String>,
}

pub struct WireInvokeResult {
    pub transaction_hash: Vec<u8>,
}

pub struct WireDeclareV3 {
    pub common: WireV3Fields,
    pub sender_address: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
    pub account_deployment_data: Vec<u8>,
    pub contract_class: WireSierraClassForSubmission,
}

pub struct WireSierraClassForSubmission {
    pub sierra_program: Vec<u8>,
    pub contract_class_version: String,
    pub entry_points_by_type: WireEntryPointsByType,
    pub abi: Option<String>,
}

pub struct WireDeclareResult {
    pub transaction_hash: Vec<u8>,
    pub class_hash: Vec<u8>,
}

pub struct WireDeployAccountV3 {
    pub common: WireV3Fields,
    pub class_hash: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<u8>,
}

pub struct WireDeployAccountResult {
    pub transaction_hash: Vec<u8>,
    pub contract_address: Vec<u8>,
}

impl WireV3Fields {
    fn into_engine(self, op: &'static str) -> Result<engine::V3Fields, NativeError> {
        let bounds = |wire: WireResourceBounds| -> Result<rpc::ResourceBounds, NativeError> {
            Ok(rpc::ResourceBounds {
                max_amount: wire.max_amount,
                max_price_per_unit: u128::from_be_bytes(
                    wire.max_price_per_unit.try_into().map_err(|_| {
                        engine::Error::not_sent(engine::Kind::InvalidParameters, op)
                    })?,
                ),
            })
        };
        let mode = |value| match value {
            WireDataAvailabilityMode::L1 => rpc::DataAvailabilityMode::L1,
            WireDataAvailabilityMode::L2 => rpc::DataAvailabilityMode::L2,
        };
        Ok(engine::V3Fields {
            signature: self.signature,
            nonce: self.nonce,
            resource_bounds: rpc::ResourceBoundsMapping {
                l1_gas: bounds(self.resource_bounds.l1_gas)?,
                l1_data_gas: bounds(self.resource_bounds.l1_data_gas)?,
                l2_gas: bounds(self.resource_bounds.l2_gas)?,
            },
            tip: self.tip,
            paymaster_data: self.paymaster_data,
            nonce_data_availability_mode: mode(self.nonce_data_availability_mode),
            fee_data_availability_mode: mode(self.fee_data_availability_mode),
        })
    }
}

fn invalid(operation: &'static str) -> NativeError {
    engine::Error::new(engine::Kind::InvalidParameters, operation).into()
}

fn bytes32(bytes: Vec<u8>, operation: &'static str) -> Result<[u8; 32], NativeError> {
    bytes.try_into().map_err(|_| invalid(operation))
}

fn felt(bytes: Vec<u8>, operation: &'static str) -> Result<rpc::Felt, NativeError> {
    let bytes = bytes32(bytes, operation)?;
    let felt = rpc::Felt::from_bytes_be(&bytes);
    if felt.to_bytes_be() != bytes {
        return Err(invalid(operation));
    }
    Ok(felt)
}

fn key(bytes: Vec<u8>, operation: &'static str) -> Result<rpc::Felt, NativeError> {
    let bytes = bytes32(bytes, operation)?;
    if bytes[0] >= 8 {
        return Err(invalid(operation));
    }
    Ok(rpc::Felt::from_bytes_be(&bytes))
}

fn felts(bytes: Vec<Vec<u8>>, operation: &'static str) -> Result<Vec<rpc::Felt>, NativeError> {
    bytes
        .into_iter()
        .map(|bytes| felt(bytes, operation))
        .collect()
}

fn block(value: WireBlockId, operation: &'static str) -> Result<rpc::BlockId, NativeError> {
    Ok(match (value.kind, value.number, value.hash) {
        (WireBlockKind::Latest, None, None) => rpc::BlockId::Tag(rpc::BlockTag::Latest),
        (WireBlockKind::L1Accepted, None, None) => rpc::BlockId::Tag(rpc::BlockTag::L1Accepted),
        (WireBlockKind::PreConfirmed, None, None) => rpc::BlockId::Tag(rpc::BlockTag::PreConfirmed),
        (WireBlockKind::Number, Some(number), None) => rpc::BlockId::Number(number),
        (WireBlockKind::Hash, None, Some(bytes)) => rpc::BlockId::Hash(felt(bytes, operation)?),
        _ => return Err(invalid(operation)),
    })
}

fn confirmed(
    value: WireBlockId,
    operation: &'static str,
) -> Result<rpc::ConfirmedBlockId, NativeError> {
    match block(value, operation)? {
        rpc::BlockId::Hash(hash) => Ok(rpc::ConfirmedBlockId::Hash(hash)),
        rpc::BlockId::Number(number) => Ok(rpc::ConfirmedBlockId::Number(number)),
        rpc::BlockId::Tag(rpc::BlockTag::Latest) => Ok(rpc::ConfirmedBlockId::Latest),
        rpc::BlockId::Tag(rpc::BlockTag::L1Accepted) => Ok(rpc::ConfirmedBlockId::L1Accepted),
        rpc::BlockId::Tag(rpc::BlockTag::PreConfirmed) => Err(invalid(operation)),
    }
}

const PROOF_FACTS: &[rpc::TransactionResponseFlag] =
    &[rpc::TransactionResponseFlag::IncludeProofFacts];

#[frb(opaque)]
pub struct NativeHttpProvider {
    inner: engine::ReadProvider,
}
impl NativeHttpProvider {
    pub async fn open(options: WireHttpOptions) -> Result<NativeHttpProvider, NativeError> {
        let inner = engine::ReadProvider::open(engine::HttpOptions {
            endpoint: options.endpoint,
            allow_local_http: options.allow_local_http,
            request_timeout: Duration::from_millis(u64::from(options.request_timeout_ms)),
            connect_timeout: Duration::from_millis(u64::from(options.connect_timeout_ms)),
            max_response_bytes: options.max_response_bytes as usize,
            max_attempts: options.max_attempts,
            headers: options
                .headers
                .into_iter()
                .map(|header| (header.name, header.value))
                .collect(),
            user_agent: options.user_agent,
        })?;
        if options.verify_version {
            inner.require_rpc_0_10_2().await?;
        }
        Ok(Self { inner })
    }
    pub async fn close(&self) {
        self.inner.close();
    }
    pub async fn add_invoke_transaction(
        &self,
        tx: WireInvokeV3,
    ) -> Result<WireInvokeResult, NativeError> {
        let result = self
            .inner
            .add_invoke_transaction(engine::InvokeV3 {
                common: tx.common.into_engine("addInvokeTransaction")?,
                sender_address: tx.sender_address,
                calldata: tx.calldata,
                account_deployment_data: tx.account_deployment_data,
                proof_facts: tx.proof_facts,
                proof: tx.proof,
            })
            .await?;
        Ok(WireInvokeResult {
            transaction_hash: result.transaction_hash.to_bytes_be().to_vec(),
        })
    }
    pub async fn spec_version(&self) -> Result<WireVersion, NativeError> {
        let version = self.inner.spec_version().await?;
        Ok(WireVersion {
            major: version.major,
            minor: version.minor,
            patch: version.patch,
            text: version.to_string(),
        })
    }
    pub async fn add_declare_transaction(
        &self,
        tx: WireDeclareV3,
    ) -> Result<WireDeclareResult, NativeError> {
        let class = tx.contract_class;
        let entries = |items: Vec<WireSierraEntryPoint>| {
            items
                .into_iter()
                .map(|item| (item.selector, item.function_idx))
                .collect()
        };
        let result = self
            .inner
            .add_declare_transaction(engine::DeclareV3 {
                common: tx.common.into_engine("addDeclareTransaction")?,
                sender_address: tx.sender_address,
                compiled_class_hash: tx.compiled_class_hash,
                account_deployment_data: tx.account_deployment_data,
                contract_class: engine::SierraClass {
                    sierra_program: class.sierra_program,
                    contract_class_version: class.contract_class_version,
                    constructor: entries(class.entry_points_by_type.constructor),
                    external: entries(class.entry_points_by_type.external),
                    l1_handler: entries(class.entry_points_by_type.l1_handler),
                    abi: class.abi,
                },
            })
            .await?;
        Ok(WireDeclareResult {
            transaction_hash: result.transaction_hash.to_bytes_be().to_vec(),
            class_hash: result.class_hash.to_bytes_be().to_vec(),
        })
    }
    pub async fn add_deploy_account_transaction(
        &self,
        tx: WireDeployAccountV3,
    ) -> Result<WireDeployAccountResult, NativeError> {
        let result = self
            .inner
            .add_deploy_account_transaction(engine::DeployAccountV3 {
                common: tx.common.into_engine("addDeployAccountTransaction")?,
                class_hash: tx.class_hash,
                contract_address_salt: tx.contract_address_salt,
                constructor_calldata: tx.constructor_calldata,
            })
            .await?;
        Ok(WireDeployAccountResult {
            transaction_hash: result.transaction_hash.to_bytes_be().to_vec(),
            contract_address: result.contract_address.to_bytes_be().to_vec(),
        })
    }
    pub async fn chain_id(&self) -> Result<Vec<u8>, NativeError> {
        Ok(self.inner.chain_id().await?.to_vec())
    }
    pub async fn block_number(&self) -> Result<u64, NativeError> {
        Ok(self.inner.block_number().await?)
    }
    pub async fn block_hash_and_number(&self) -> Result<WireBlockHashAndNumber, NativeError> {
        Ok(self.inner.block_hash_and_number().await?.into())
    }
    pub async fn syncing(&self) -> Result<WireSyncStatusType, NativeError> {
        Ok(self.inner.syncing().await?.into())
    }
    pub async fn get_block_with_tx_hashes(
        &self,
        id: WireBlockId,
    ) -> Result<WireMaybePreConfirmedBlockWithTxHashes, NativeError> {
        Ok(self
            .inner
            .get_block_with_tx_hashes(block(id, "getBlockWithTxHashes")?)
            .await?
            .into())
    }
    pub async fn get_block_with_txs(
        &self,
        id: WireBlockId,
        proof_facts: bool,
    ) -> Result<WireMaybePreConfirmedBlockWithTxs, NativeError> {
        Ok(self
            .inner
            .get_block_with_txs(
                block(id, "getBlockWithTxs")?,
                proof_facts.then_some(PROOF_FACTS),
            )
            .await?
            .into())
    }
    pub async fn get_block_with_receipts(
        &self,
        id: WireBlockId,
        proof_facts: bool,
    ) -> Result<WireMaybePreConfirmedBlockWithReceipts, NativeError> {
        Ok(self
            .inner
            .get_block_with_receipts(
                block(id, "getBlockWithReceipts")?,
                proof_facts.then_some(PROOF_FACTS),
            )
            .await?
            .into())
    }
    pub async fn get_block_transaction_count(&self, id: WireBlockId) -> Result<u64, NativeError> {
        Ok(self
            .inner
            .get_block_transaction_count(block(id, "getBlockTransactionCount")?)
            .await?)
    }
    pub async fn get_state_update(
        &self,
        id: WireBlockId,
        addresses: Option<Vec<Vec<u8>>>,
    ) -> Result<WireMaybePreConfirmedStateUpdate, NativeError> {
        const OP: &str = "getStateUpdate";
        Ok(self
            .inner
            .get_state_update(
                block(id, OP)?,
                addresses.map(|xs| felts(xs, OP)).transpose()?,
            )
            .await?
            .into())
    }
    pub async fn get_transaction_by_hash(
        &self,
        hash: Vec<u8>,
        proof_facts: bool,
    ) -> Result<WireTransaction, NativeError> {
        Ok(self
            .inner
            .get_transaction_by_hash(
                felt(hash, "getTransactionByHash")?,
                proof_facts.then_some(PROOF_FACTS),
            )
            .await?
            .into())
    }
    pub async fn get_transaction_by_block_id_and_index(
        &self,
        id: WireBlockId,
        index: u64,
        proof_facts: bool,
    ) -> Result<WireTransaction, NativeError> {
        Ok(self
            .inner
            .get_transaction_by_block_id_and_index(
                block(id, "getTransactionByBlockIdAndIndex")?,
                index,
                proof_facts.then_some(PROOF_FACTS),
            )
            .await?
            .into())
    }
    pub async fn get_transaction_receipt(
        &self,
        hash: Vec<u8>,
    ) -> Result<WireTransactionReceiptWithBlockInfo, NativeError> {
        Ok(self
            .inner
            .get_transaction_receipt(felt(hash, "getTransactionReceipt")?)
            .await?
            .into())
    }
    pub async fn get_transaction_status(
        &self,
        hash: Vec<u8>,
    ) -> Result<WireTransactionStatus, NativeError> {
        Ok(self
            .inner
            .get_transaction_status(felt(hash, "getTransactionStatus")?)
            .await?
            .into())
    }
    pub async fn get_messages_status(
        &self,
        l1_hash: Vec<u8>,
    ) -> Result<Vec<WireMessageStatus>, NativeError> {
        let hash = rpc::Hash256::from_bytes(bytes32(l1_hash, "getMessagesStatus")?);
        Ok(self
            .inner
            .get_messages_status(hash)
            .await?
            .into_iter()
            .map(Into::into)
            .collect())
    }
    pub async fn get_storage_at(
        &self,
        address: Vec<u8>,
        storage_key: Vec<u8>,
        id: WireBlockId,
        include_last_update: bool,
    ) -> Result<WireGetStorageAtResult, NativeError> {
        const OP: &str = "getStorageAt";
        const FLAGS: &[rpc::StorageResponseFlag] =
            &[rpc::StorageResponseFlag::IncludeLastUpdateBlock];
        Ok(self
            .inner
            .get_storage_at(
                felt(address, OP)?,
                key(storage_key, OP)?,
                block(id, OP)?,
                include_last_update.then_some(FLAGS),
            )
            .await?
            .into())
    }
    pub async fn get_class(
        &self,
        id: WireBlockId,
        hash: Vec<u8>,
    ) -> Result<WireContractClass, NativeError> {
        const OP: &str = "getClass";
        Ok(self
            .inner
            .get_class(block(id, OP)?, felt(hash, OP)?)
            .await?
            .into())
    }
    pub async fn get_class_hash_at(
        &self,
        id: WireBlockId,
        address: Vec<u8>,
    ) -> Result<Vec<u8>, NativeError> {
        const OP: &str = "getClassHashAt";
        Ok(self
            .inner
            .get_class_hash_at(block(id, OP)?, felt(address, OP)?)
            .await?
            .to_bytes_be()
            .to_vec())
    }
    pub async fn get_class_at(
        &self,
        id: WireBlockId,
        address: Vec<u8>,
    ) -> Result<WireContractClass, NativeError> {
        const OP: &str = "getClassAt";
        Ok(self
            .inner
            .get_class_at(block(id, OP)?, felt(address, OP)?)
            .await?
            .into())
    }
    pub async fn get_nonce(
        &self,
        id: WireBlockId,
        address: Vec<u8>,
    ) -> Result<Vec<u8>, NativeError> {
        const OP: &str = "getNonce";
        Ok(self
            .inner
            .get_nonce(block(id, OP)?, felt(address, OP)?)
            .await?
            .to_bytes_be()
            .to_vec())
    }
    pub async fn call(
        &self,
        request: WireFunctionCall,
        id: WireBlockId,
    ) -> Result<Vec<Vec<u8>>, NativeError> {
        const OP: &str = "call";
        let request = rpc::FunctionCall {
            contract_address: felt(request.address, OP)?,
            entry_point_selector: felt(request.selector, OP)?,
            calldata: felts(request.calldata, OP)?,
        };
        Ok(self
            .inner
            .call(request, block(id, OP)?)
            .await?
            .into_iter()
            .map(|item| item.to_bytes_be().to_vec())
            .collect())
    }
    pub async fn get_events(&self, query: WireEventQuery) -> Result<WireEventsPage, NativeError> {
        const OP: &str = "getEvents";
        if query.chunk_size == 0 {
            return Err(invalid(OP));
        }
        let addresses = query.addresses.map(|items| felts(items, OP)).transpose()?;
        let address = addresses.map(|items| match items.as_slice() {
            [address] => rpc::AddressFilter::Single(*address),
            _ => rpc::AddressFilter::Multiple(items),
        });
        let keys = query
            .keys
            .map(|groups| groups.into_iter().map(|items| felts(items, OP)).collect())
            .transpose()?;
        Ok(self
            .inner
            .get_events(
                rpc::EventFilter {
                    from_block: query.from_block.map(|v| block(v, OP)).transpose()?,
                    to_block: query.to_block.map(|v| block(v, OP)).transpose()?,
                    address,
                    keys,
                },
                query.continuation_token,
                u64::from(query.chunk_size),
            )
            .await?
            .into())
    }
    pub async fn get_storage_proof(
        &self,
        id: WireBlockId,
        class_hashes: Vec<Vec<u8>>,
        addresses: Vec<Vec<u8>>,
        groups: Vec<WireProofStorageKeys>,
    ) -> Result<WireStorageProof, NativeError> {
        const OP: &str = "getStorageProof";
        let keys = groups
            .into_iter()
            .map(|group| {
                Ok(rpc::ContractStorageKeys {
                    contract_address: felt(group.address, OP)?,
                    storage_keys: group
                        .keys
                        .into_iter()
                        .map(|bytes| Ok(rpc::StorageKey(format!("{:#x}", key(bytes, OP)?))))
                        .collect::<Result<_, NativeError>>()?,
                })
            })
            .collect::<Result<Vec<_>, NativeError>>()?;
        Ok(self
            .inner
            .get_storage_proof(
                confirmed(id, OP)?,
                &felts(class_hashes, OP)?,
                &felts(addresses, OP)?,
                &keys,
            )
            .await?
            .into())
    }
    pub async fn trace_transaction(
        &self,
        hash: Vec<u8>,
    ) -> Result<WireTransactionTrace, NativeError> {
        Ok(self
            .inner
            .trace_transaction(felt(hash, "traceTransaction")?)
            .await?
            .into())
    }
    pub async fn trace_block_transactions(
        &self,
        id: WireBlockId,
        initial_reads: bool,
    ) -> Result<WireTraceBlockTransactionsResult, NativeError> {
        const OP: &str = "traceBlockTransactions";
        const FLAGS: &[rpc::TraceFlag] = &[rpc::TraceFlag::ReturnInitialReads];
        Ok(self
            .inner
            .trace_block_transactions(confirmed(id, OP)?, initial_reads.then_some(FLAGS))
            .await?
            .into())
    }
}
