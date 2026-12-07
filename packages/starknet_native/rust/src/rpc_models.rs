//! Typed bridge DTOs for RPC 0.10.2. Upstream types own all wire serialization.

use sn_engine::protocol as rpc;

pub struct WireBinaryNode {
    pub left: Vec<u8>,
    pub right: Vec<u8>,
}
impl From<rpc::BinaryNode> for WireBinaryNode {
    fn from(value: rpc::BinaryNode) -> Self {
        Self {
            left: value.left.to_bytes_be().to_vec(),
            right: value.right.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireBlockHashAndNumber {
    pub block_hash: Vec<u8>,
    pub block_number: u64,
}
impl From<rpc::BlockHashAndNumber> for WireBlockHashAndNumber {
    fn from(value: rpc::BlockHashAndNumber) -> Self {
        Self {
            block_hash: value.block_hash.to_bytes_be().to_vec(),
            block_number: value.block_number,
        }
    }
}

pub enum WireBlockStatus {
    PreConfirmed,
    AcceptedOnL2,
    AcceptedOnL1,
}
impl From<rpc::BlockStatus> for WireBlockStatus {
    fn from(value: rpc::BlockStatus) -> Self {
        match value {
            rpc::BlockStatus::PreConfirmed => Self::PreConfirmed,
            rpc::BlockStatus::AcceptedOnL2 => Self::AcceptedOnL2,
            rpc::BlockStatus::AcceptedOnL1 => Self::AcceptedOnL1,
        }
    }
}

pub struct WireBlockWithReceipts {
    pub status: WireBlockStatus,
    pub block_hash: Vec<u8>,
    pub parent_hash: Vec<u8>,
    pub block_number: u64,
    pub new_root: Vec<u8>,
    pub timestamp: u64,
    pub sequencer_address: Vec<u8>,
    pub l1_gas_price: WireResourcePrice,
    pub l2_gas_price: WireResourcePrice,
    pub l1_data_gas_price: WireResourcePrice,
    pub l1_da_mode: WireL1DataAvailabilityMode,
    pub starknet_version: String,
    pub event_commitment: Vec<u8>,
    pub transaction_commitment: Vec<u8>,
    pub receipt_commitment: Vec<u8>,
    pub state_diff_commitment: Vec<u8>,
    pub event_count: u64,
    pub transaction_count: u64,
    pub state_diff_length: u64,
    pub transactions: Vec<WireTransactionWithReceipt>,
}
impl From<rpc::BlockWithReceipts> for WireBlockWithReceipts {
    fn from(value: rpc::BlockWithReceipts) -> Self {
        Self {
            status: value.status.into(),
            block_hash: value.block_hash.to_bytes_be().to_vec(),
            parent_hash: value.parent_hash.to_bytes_be().to_vec(),
            block_number: value.block_number,
            new_root: value.new_root.to_bytes_be().to_vec(),
            timestamp: value.timestamp,
            sequencer_address: value.sequencer_address.to_bytes_be().to_vec(),
            l1_gas_price: value.l1_gas_price.into(),
            l2_gas_price: value.l2_gas_price.into(),
            l1_data_gas_price: value.l1_data_gas_price.into(),
            l1_da_mode: value.l1_da_mode.into(),
            starknet_version: value.starknet_version,
            event_commitment: value.event_commitment.to_bytes_be().to_vec(),
            transaction_commitment: value.transaction_commitment.to_bytes_be().to_vec(),
            receipt_commitment: value.receipt_commitment.to_bytes_be().to_vec(),
            state_diff_commitment: value.state_diff_commitment.to_bytes_be().to_vec(),
            event_count: value.event_count,
            transaction_count: value.transaction_count,
            state_diff_length: value.state_diff_length,
            transactions: value
                .transactions
                .into_iter()
                .map(|item| item.into())
                .collect(),
        }
    }
}

pub struct WireBlockWithTxHashes {
    pub status: WireBlockStatus,
    pub block_hash: Vec<u8>,
    pub parent_hash: Vec<u8>,
    pub block_number: u64,
    pub new_root: Vec<u8>,
    pub timestamp: u64,
    pub sequencer_address: Vec<u8>,
    pub l1_gas_price: WireResourcePrice,
    pub l2_gas_price: WireResourcePrice,
    pub l1_data_gas_price: WireResourcePrice,
    pub l1_da_mode: WireL1DataAvailabilityMode,
    pub starknet_version: String,
    pub event_commitment: Vec<u8>,
    pub transaction_commitment: Vec<u8>,
    pub receipt_commitment: Vec<u8>,
    pub state_diff_commitment: Vec<u8>,
    pub event_count: u64,
    pub transaction_count: u64,
    pub state_diff_length: u64,
    pub transactions: Vec<Vec<u8>>,
}
impl From<rpc::BlockWithTxHashes> for WireBlockWithTxHashes {
    fn from(value: rpc::BlockWithTxHashes) -> Self {
        Self {
            status: value.status.into(),
            block_hash: value.block_hash.to_bytes_be().to_vec(),
            parent_hash: value.parent_hash.to_bytes_be().to_vec(),
            block_number: value.block_number,
            new_root: value.new_root.to_bytes_be().to_vec(),
            timestamp: value.timestamp,
            sequencer_address: value.sequencer_address.to_bytes_be().to_vec(),
            l1_gas_price: value.l1_gas_price.into(),
            l2_gas_price: value.l2_gas_price.into(),
            l1_data_gas_price: value.l1_data_gas_price.into(),
            l1_da_mode: value.l1_da_mode.into(),
            starknet_version: value.starknet_version,
            event_commitment: value.event_commitment.to_bytes_be().to_vec(),
            transaction_commitment: value.transaction_commitment.to_bytes_be().to_vec(),
            receipt_commitment: value.receipt_commitment.to_bytes_be().to_vec(),
            state_diff_commitment: value.state_diff_commitment.to_bytes_be().to_vec(),
            event_count: value.event_count,
            transaction_count: value.transaction_count,
            state_diff_length: value.state_diff_length,
            transactions: value
                .transactions
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireBlockWithTxs {
    pub status: WireBlockStatus,
    pub block_hash: Vec<u8>,
    pub parent_hash: Vec<u8>,
    pub block_number: u64,
    pub new_root: Vec<u8>,
    pub timestamp: u64,
    pub sequencer_address: Vec<u8>,
    pub l1_gas_price: WireResourcePrice,
    pub l2_gas_price: WireResourcePrice,
    pub l1_data_gas_price: WireResourcePrice,
    pub l1_da_mode: WireL1DataAvailabilityMode,
    pub starknet_version: String,
    pub event_commitment: Vec<u8>,
    pub transaction_commitment: Vec<u8>,
    pub receipt_commitment: Vec<u8>,
    pub state_diff_commitment: Vec<u8>,
    pub event_count: u64,
    pub transaction_count: u64,
    pub state_diff_length: u64,
    pub transactions: Vec<WireTransaction>,
}
impl From<rpc::BlockWithTxs> for WireBlockWithTxs {
    fn from(value: rpc::BlockWithTxs) -> Self {
        Self {
            status: value.status.into(),
            block_hash: value.block_hash.to_bytes_be().to_vec(),
            parent_hash: value.parent_hash.to_bytes_be().to_vec(),
            block_number: value.block_number,
            new_root: value.new_root.to_bytes_be().to_vec(),
            timestamp: value.timestamp,
            sequencer_address: value.sequencer_address.to_bytes_be().to_vec(),
            l1_gas_price: value.l1_gas_price.into(),
            l2_gas_price: value.l2_gas_price.into(),
            l1_data_gas_price: value.l1_data_gas_price.into(),
            l1_da_mode: value.l1_da_mode.into(),
            starknet_version: value.starknet_version,
            event_commitment: value.event_commitment.to_bytes_be().to_vec(),
            transaction_commitment: value.transaction_commitment.to_bytes_be().to_vec(),
            receipt_commitment: value.receipt_commitment.to_bytes_be().to_vec(),
            state_diff_commitment: value.state_diff_commitment.to_bytes_be().to_vec(),
            event_count: value.event_count,
            transaction_count: value.transaction_count,
            state_diff_length: value.state_diff_length,
            transactions: value
                .transactions
                .into_iter()
                .map(|item| item.into())
                .collect(),
        }
    }
}

pub enum WireCallType {
    LibraryCall,
    Call,
    Delegate,
}
impl From<rpc::CallType> for WireCallType {
    fn from(value: rpc::CallType) -> Self {
        match value {
            rpc::CallType::LibraryCall => Self::LibraryCall,
            rpc::CallType::Call => Self::Call,
            rpc::CallType::Delegate => Self::Delegate,
        }
    }
}

pub struct WireCompressedLegacyContractClass {
    pub program: Vec<u8>,
    pub entry_points_by_type: WireLegacyEntryPointsByType,
    pub abi: Option<Vec<WireLegacyContractAbiEntry>>,
}
impl From<rpc::CompressedLegacyContractClass> for WireCompressedLegacyContractClass {
    fn from(value: rpc::CompressedLegacyContractClass) -> Self {
        Self {
            program: value.program,
            entry_points_by_type: value.entry_points_by_type.into(),
            abi: value
                .abi
                .map(|item| item.into_iter().map(|item| item.into()).collect()),
        }
    }
}

#[derive(Default)]
pub enum WireContractClassKind {
    #[default]
    Sierra,
    Legacy,
}
#[derive(Default)]
pub struct WireContractClass {
    pub kind: WireContractClassKind,
    pub sierra: Option<WireFlattenedSierraClass>,
    pub legacy: Option<WireCompressedLegacyContractClass>,
}
impl From<rpc::ContractClass> for WireContractClass {
    fn from(value: rpc::ContractClass) -> Self {
        match value {
            rpc::ContractClass::Sierra(value) => Self {
                kind: WireContractClassKind::Sierra,
                sierra: Some(value.into()),
                ..Self::default()
            },
            rpc::ContractClass::Legacy(value) => Self {
                kind: WireContractClassKind::Legacy,
                legacy: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireContractLeafData {
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
    pub storage_root: Option<Vec<u8>>,
}
impl From<rpc::ContractLeafData> for WireContractLeafData {
    fn from(value: rpc::ContractLeafData) -> Self {
        Self {
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            storage_root: value.storage_root.map(|item| item.to_bytes_be().to_vec()),
        }
    }
}

pub struct WireContractsProof {
    pub nodes: Vec<WireMerkleProofNode>,
    pub contract_leaves_data: Vec<WireContractLeafData>,
}
impl From<rpc::ContractsProof> for WireContractsProof {
    fn from(value: rpc::ContractsProof) -> Self {
        Self {
            nodes: value
                .nodes
                .into_iter()
                .map(|(hash, node)| WireMerkleProofNode {
                    hash: hash.to_bytes_be().to_vec(),
                    node: node.into(),
                })
                .collect(),
            contract_leaves_data: value
                .contract_leaves_data
                .into_iter()
                .map(|item| item.into())
                .collect(),
        }
    }
}

pub struct WireContractStorageDiffItem {
    pub address: Vec<u8>,
    pub storage_entries: Vec<WireStorageEntry>,
}
impl From<rpc::ContractStorageDiffItem> for WireContractStorageDiffItem {
    fn from(value: rpc::ContractStorageDiffItem) -> Self {
        Self {
            address: value.address.to_bytes_be().to_vec(),
            storage_entries: value
                .storage_entries
                .into_iter()
                .map(|item| item.into())
                .collect(),
        }
    }
}

pub enum WireDataAvailabilityMode {
    L1,
    L2,
}
impl From<rpc::DataAvailabilityMode> for WireDataAvailabilityMode {
    fn from(value: rpc::DataAvailabilityMode) -> Self {
        match value {
            rpc::DataAvailabilityMode::L1 => Self::L1,
            rpc::DataAvailabilityMode::L2 => Self::L2,
        }
    }
}

pub struct WireDeclaredClassItem {
    pub class_hash: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
}
impl From<rpc::DeclaredClassItem> for WireDeclaredClassItem {
    fn from(value: rpc::DeclaredClassItem) -> Self {
        Self {
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            compiled_class_hash: value.compiled_class_hash.to_bytes_be().to_vec(),
        }
    }
}

#[derive(Default)]
pub enum WireDeclareTransactionKind {
    #[default]
    V0,
    V1,
    V2,
    V3,
}
#[derive(Default)]
pub struct WireDeclareTransaction {
    pub kind: WireDeclareTransactionKind,
    pub v0: Option<WireDeclareTransactionV0>,
    pub v1: Option<WireDeclareTransactionV1>,
    pub v2: Option<WireDeclareTransactionV2>,
    pub v3: Option<WireDeclareTransactionV3>,
}
impl From<rpc::DeclareTransaction> for WireDeclareTransaction {
    fn from(value: rpc::DeclareTransaction) -> Self {
        match value {
            rpc::DeclareTransaction::V0(value) => Self {
                kind: WireDeclareTransactionKind::V0,
                v0: Some(value.into()),
                ..Self::default()
            },
            rpc::DeclareTransaction::V1(value) => Self {
                kind: WireDeclareTransactionKind::V1,
                v1: Some(value.into()),
                ..Self::default()
            },
            rpc::DeclareTransaction::V2(value) => Self {
                kind: WireDeclareTransactionKind::V2,
                v2: Some(value.into()),
                ..Self::default()
            },
            rpc::DeclareTransaction::V3(value) => Self {
                kind: WireDeclareTransactionKind::V3,
                v3: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireDeclareTransactionContentKind {
    #[default]
    V0,
    V1,
    V2,
    V3,
}
#[derive(Default)]
pub struct WireDeclareTransactionContent {
    pub kind: WireDeclareTransactionContentKind,
    pub v0: Option<WireDeclareTransactionV0Content>,
    pub v1: Option<WireDeclareTransactionV1Content>,
    pub v2: Option<WireDeclareTransactionV2Content>,
    pub v3: Option<WireDeclareTransactionV3Content>,
}
impl From<rpc::DeclareTransactionContent> for WireDeclareTransactionContent {
    fn from(value: rpc::DeclareTransactionContent) -> Self {
        match value {
            rpc::DeclareTransactionContent::V0(value) => Self {
                kind: WireDeclareTransactionContentKind::V0,
                v0: Some(value.into()),
                ..Self::default()
            },
            rpc::DeclareTransactionContent::V1(value) => Self {
                kind: WireDeclareTransactionContentKind::V1,
                v1: Some(value.into()),
                ..Self::default()
            },
            rpc::DeclareTransactionContent::V2(value) => Self {
                kind: WireDeclareTransactionContentKind::V2,
                v2: Some(value.into()),
                ..Self::default()
            },
            rpc::DeclareTransactionContent::V3(value) => Self {
                kind: WireDeclareTransactionContentKind::V3,
                v3: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireDeclareTransactionReceipt {
    pub transaction_hash: Vec<u8>,
    pub actual_fee: WireFeePayment,
    pub finality_status: WireTransactionFinalityStatus,
    pub messages_sent: Vec<WireMsgToL1>,
    pub events: Vec<WireEvent>,
    pub execution_resources: WireExecutionResources,
    pub execution_result: WireExecutionResult,
}
impl From<rpc::DeclareTransactionReceipt> for WireDeclareTransactionReceipt {
    fn from(value: rpc::DeclareTransactionReceipt) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            actual_fee: value.actual_fee.into(),
            finality_status: value.finality_status.into(),
            messages_sent: value
                .messages_sent
                .into_iter()
                .map(|item| item.into())
                .collect(),
            events: value.events.into_iter().map(|item| item.into()).collect(),
            execution_resources: value.execution_resources.into(),
            execution_result: value.execution_result.into(),
        }
    }
}

pub struct WireDeclareTransactionTrace {
    pub validate_invocation: Option<WireFunctionInvocation>,
    pub fee_transfer_invocation: Option<WireFunctionInvocation>,
    pub state_diff: Option<WireStateDiff>,
    pub execution_resources: WireExecutionResources,
}
impl From<rpc::DeclareTransactionTrace> for WireDeclareTransactionTrace {
    fn from(value: rpc::DeclareTransactionTrace) -> Self {
        Self {
            validate_invocation: value.validate_invocation.map(|item| item.into()),
            fee_transfer_invocation: value.fee_transfer_invocation.map(|item| item.into()),
            state_diff: value.state_diff.map(|item| item.into()),
            execution_resources: value.execution_resources.into(),
        }
    }
}

pub struct WireDeclareTransactionV0 {
    pub transaction_hash: Vec<u8>,
    pub sender_address: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeclareTransactionV0> for WireDeclareTransactionV0 {
    fn from(value: rpc::DeclareTransactionV0) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeclareTransactionV0Content {
    pub sender_address: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeclareTransactionV0Content> for WireDeclareTransactionV0Content {
    fn from(value: rpc::DeclareTransactionV0Content) -> Self {
        Self {
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeclareTransactionV1 {
    pub transaction_hash: Vec<u8>,
    pub sender_address: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeclareTransactionV1> for WireDeclareTransactionV1 {
    fn from(value: rpc::DeclareTransactionV1) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeclareTransactionV1Content {
    pub sender_address: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeclareTransactionV1Content> for WireDeclareTransactionV1Content {
    fn from(value: rpc::DeclareTransactionV1Content) -> Self {
        Self {
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeclareTransactionV2 {
    pub transaction_hash: Vec<u8>,
    pub sender_address: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeclareTransactionV2> for WireDeclareTransactionV2 {
    fn from(value: rpc::DeclareTransactionV2) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            compiled_class_hash: value.compiled_class_hash.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeclareTransactionV2Content {
    pub sender_address: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeclareTransactionV2Content> for WireDeclareTransactionV2Content {
    fn from(value: rpc::DeclareTransactionV2Content) -> Self {
        Self {
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            compiled_class_hash: value.compiled_class_hash.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeclareTransactionV3 {
    pub transaction_hash: Vec<u8>,
    pub sender_address: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<Vec<u8>>,
    pub account_deployment_data: Vec<Vec<u8>>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
}
impl From<rpc::DeclareTransactionV3> for WireDeclareTransactionV3 {
    fn from(value: rpc::DeclareTransactionV3) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            compiled_class_hash: value.compiled_class_hash.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            resource_bounds: value.resource_bounds.into(),
            tip: value.tip,
            paymaster_data: value
                .paymaster_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            account_deployment_data: value
                .account_deployment_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce_data_availability_mode: value.nonce_data_availability_mode.into(),
            fee_data_availability_mode: value.fee_data_availability_mode.into(),
        }
    }
}

pub struct WireDeclareTransactionV3Content {
    pub sender_address: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub class_hash: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<Vec<u8>>,
    pub account_deployment_data: Vec<Vec<u8>>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
}
impl From<rpc::DeclareTransactionV3Content> for WireDeclareTransactionV3Content {
    fn from(value: rpc::DeclareTransactionV3Content) -> Self {
        Self {
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            compiled_class_hash: value.compiled_class_hash.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            resource_bounds: value.resource_bounds.into(),
            tip: value.tip,
            paymaster_data: value
                .paymaster_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            account_deployment_data: value
                .account_deployment_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce_data_availability_mode: value.nonce_data_availability_mode.into(),
            fee_data_availability_mode: value.fee_data_availability_mode.into(),
        }
    }
}

#[derive(Default)]
pub enum WireDeployAccountTransactionKind {
    #[default]
    V1,
    V3,
}
#[derive(Default)]
pub struct WireDeployAccountTransaction {
    pub kind: WireDeployAccountTransactionKind,
    pub v1: Option<WireDeployAccountTransactionV1>,
    pub v3: Option<WireDeployAccountTransactionV3>,
}
impl From<rpc::DeployAccountTransaction> for WireDeployAccountTransaction {
    fn from(value: rpc::DeployAccountTransaction) -> Self {
        match value {
            rpc::DeployAccountTransaction::V1(value) => Self {
                kind: WireDeployAccountTransactionKind::V1,
                v1: Some(value.into()),
                ..Self::default()
            },
            rpc::DeployAccountTransaction::V3(value) => Self {
                kind: WireDeployAccountTransactionKind::V3,
                v3: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireDeployAccountTransactionContentKind {
    #[default]
    V1,
    V3,
}
#[derive(Default)]
pub struct WireDeployAccountTransactionContent {
    pub kind: WireDeployAccountTransactionContentKind,
    pub v1: Option<WireDeployAccountTransactionV1Content>,
    pub v3: Option<WireDeployAccountTransactionV3Content>,
}
impl From<rpc::DeployAccountTransactionContent> for WireDeployAccountTransactionContent {
    fn from(value: rpc::DeployAccountTransactionContent) -> Self {
        match value {
            rpc::DeployAccountTransactionContent::V1(value) => Self {
                kind: WireDeployAccountTransactionContentKind::V1,
                v1: Some(value.into()),
                ..Self::default()
            },
            rpc::DeployAccountTransactionContent::V3(value) => Self {
                kind: WireDeployAccountTransactionContentKind::V3,
                v3: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireDeployAccountTransactionReceipt {
    pub transaction_hash: Vec<u8>,
    pub actual_fee: WireFeePayment,
    pub finality_status: WireTransactionFinalityStatus,
    pub messages_sent: Vec<WireMsgToL1>,
    pub events: Vec<WireEvent>,
    pub execution_resources: WireExecutionResources,
    pub execution_result: WireExecutionResult,
    pub contract_address: Vec<u8>,
}
impl From<rpc::DeployAccountTransactionReceipt> for WireDeployAccountTransactionReceipt {
    fn from(value: rpc::DeployAccountTransactionReceipt) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            actual_fee: value.actual_fee.into(),
            finality_status: value.finality_status.into(),
            messages_sent: value
                .messages_sent
                .into_iter()
                .map(|item| item.into())
                .collect(),
            events: value.events.into_iter().map(|item| item.into()).collect(),
            execution_resources: value.execution_resources.into(),
            execution_result: value.execution_result.into(),
            contract_address: value.contract_address.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeployAccountTransactionTrace {
    pub validate_invocation: Option<WireFunctionInvocation>,
    pub constructor_invocation: WireFunctionInvocation,
    pub fee_transfer_invocation: Option<WireFunctionInvocation>,
    pub state_diff: Option<WireStateDiff>,
    pub execution_resources: WireExecutionResources,
}
impl From<rpc::DeployAccountTransactionTrace> for WireDeployAccountTransactionTrace {
    fn from(value: rpc::DeployAccountTransactionTrace) -> Self {
        Self {
            validate_invocation: value.validate_invocation.map(|item| item.into()),
            constructor_invocation: value.constructor_invocation.into(),
            fee_transfer_invocation: value.fee_transfer_invocation.map(|item| item.into()),
            state_diff: value.state_diff.map(|item| item.into()),
            execution_resources: value.execution_resources.into(),
        }
    }
}

pub struct WireDeployAccountTransactionV1 {
    pub transaction_hash: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeployAccountTransactionV1> for WireDeployAccountTransactionV1 {
    fn from(value: rpc::DeployAccountTransactionV1) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            contract_address_salt: value.contract_address_salt.to_bytes_be().to_vec(),
            constructor_calldata: value
                .constructor_calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeployAccountTransactionV1Content {
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeployAccountTransactionV1Content> for WireDeployAccountTransactionV1Content {
    fn from(value: rpc::DeployAccountTransactionV1Content) -> Self {
        Self {
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            contract_address_salt: value.contract_address_salt.to_bytes_be().to_vec(),
            constructor_calldata: value
                .constructor_calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeployAccountTransactionV3 {
    pub transaction_hash: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<Vec<u8>>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
}
impl From<rpc::DeployAccountTransactionV3> for WireDeployAccountTransactionV3 {
    fn from(value: rpc::DeployAccountTransactionV3) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            contract_address_salt: value.contract_address_salt.to_bytes_be().to_vec(),
            constructor_calldata: value
                .constructor_calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            resource_bounds: value.resource_bounds.into(),
            tip: value.tip,
            paymaster_data: value
                .paymaster_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce_data_availability_mode: value.nonce_data_availability_mode.into(),
            fee_data_availability_mode: value.fee_data_availability_mode.into(),
        }
    }
}

pub struct WireDeployAccountTransactionV3Content {
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<Vec<u8>>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
}
impl From<rpc::DeployAccountTransactionV3Content> for WireDeployAccountTransactionV3Content {
    fn from(value: rpc::DeployAccountTransactionV3Content) -> Self {
        Self {
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            contract_address_salt: value.contract_address_salt.to_bytes_be().to_vec(),
            constructor_calldata: value
                .constructor_calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            resource_bounds: value.resource_bounds.into(),
            tip: value.tip,
            paymaster_data: value
                .paymaster_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce_data_availability_mode: value.nonce_data_availability_mode.into(),
            fee_data_availability_mode: value.fee_data_availability_mode.into(),
        }
    }
}

pub struct WireDeployedContractItem {
    pub address: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeployedContractItem> for WireDeployedContractItem {
    fn from(value: rpc::DeployedContractItem) -> Self {
        Self {
            address: value.address.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeployTransaction {
    pub transaction_hash: Vec<u8>,
    pub version: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeployTransaction> for WireDeployTransaction {
    fn from(value: rpc::DeployTransaction) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            version: value.version.to_bytes_be().to_vec(),
            contract_address_salt: value.contract_address_salt.to_bytes_be().to_vec(),
            constructor_calldata: value
                .constructor_calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeployTransactionContent {
    pub version: Vec<u8>,
    pub contract_address_salt: Vec<u8>,
    pub constructor_calldata: Vec<Vec<u8>>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::DeployTransactionContent> for WireDeployTransactionContent {
    fn from(value: rpc::DeployTransactionContent) -> Self {
        Self {
            version: value.version.to_bytes_be().to_vec(),
            contract_address_salt: value.contract_address_salt.to_bytes_be().to_vec(),
            constructor_calldata: value
                .constructor_calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireDeployTransactionReceipt {
    pub transaction_hash: Vec<u8>,
    pub actual_fee: WireFeePayment,
    pub finality_status: WireTransactionFinalityStatus,
    pub messages_sent: Vec<WireMsgToL1>,
    pub events: Vec<WireEvent>,
    pub execution_resources: WireExecutionResources,
    pub execution_result: WireExecutionResult,
    pub contract_address: Vec<u8>,
}
impl From<rpc::DeployTransactionReceipt> for WireDeployTransactionReceipt {
    fn from(value: rpc::DeployTransactionReceipt) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            actual_fee: value.actual_fee.into(),
            finality_status: value.finality_status.into(),
            messages_sent: value
                .messages_sent
                .into_iter()
                .map(|item| item.into())
                .collect(),
            events: value.events.into_iter().map(|item| item.into()).collect(),
            execution_resources: value.execution_resources.into(),
            execution_result: value.execution_result.into(),
            contract_address: value.contract_address.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireEdgeNode {
    pub path: Vec<u8>,
    pub length: u64,
    pub child: Vec<u8>,
}
impl From<rpc::EdgeNode> for WireEdgeNode {
    fn from(value: rpc::EdgeNode) -> Self {
        Self {
            path: value.path.to_bytes_be().to_vec(),
            length: value.length,
            child: value.child.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireEmittedEvent {
    pub from_address: Vec<u8>,
    pub keys: Vec<Vec<u8>>,
    pub data: Vec<Vec<u8>>,
    pub block_hash: Option<Vec<u8>>,
    pub block_number: Option<u64>,
    pub transaction_hash: Vec<u8>,
    pub transaction_index: u64,
    pub event_index: u64,
}
impl From<rpc::EmittedEvent> for WireEmittedEvent {
    fn from(value: rpc::EmittedEvent) -> Self {
        Self {
            from_address: value.from_address.to_bytes_be().to_vec(),
            keys: value
                .keys
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            data: value
                .data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            block_hash: value.block_hash.map(|item| item.to_bytes_be().to_vec()),
            block_number: value.block_number,
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            transaction_index: value.transaction_index,
            event_index: value.event_index,
        }
    }
}

pub struct WireEntryPointsByType {
    pub constructor: Vec<WireSierraEntryPoint>,
    pub external: Vec<WireSierraEntryPoint>,
    pub l1_handler: Vec<WireSierraEntryPoint>,
}
impl From<rpc::EntryPointsByType> for WireEntryPointsByType {
    fn from(value: rpc::EntryPointsByType) -> Self {
        Self {
            constructor: value
                .constructor
                .into_iter()
                .map(|item| item.into())
                .collect(),
            external: value.external.into_iter().map(|item| item.into()).collect(),
            l1_handler: value
                .l1_handler
                .into_iter()
                .map(|item| item.into())
                .collect(),
        }
    }
}

pub enum WireEntryPointType {
    External,
    L1Handler,
    Constructor,
}
impl From<rpc::EntryPointType> for WireEntryPointType {
    fn from(value: rpc::EntryPointType) -> Self {
        match value {
            rpc::EntryPointType::External => Self::External,
            rpc::EntryPointType::L1Handler => Self::L1Handler,
            rpc::EntryPointType::Constructor => Self::Constructor,
        }
    }
}

pub struct WireEvent {
    pub from_address: Vec<u8>,
    pub keys: Vec<Vec<u8>>,
    pub data: Vec<Vec<u8>>,
}
impl From<rpc::Event> for WireEvent {
    fn from(value: rpc::Event) -> Self {
        Self {
            from_address: value.from_address.to_bytes_be().to_vec(),
            keys: value
                .keys
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            data: value
                .data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireEventsPage {
    pub events: Vec<WireEmittedEvent>,
    pub continuation_token: Option<String>,
}
impl From<rpc::EventsPage> for WireEventsPage {
    fn from(value: rpc::EventsPage) -> Self {
        Self {
            events: value.events.into_iter().map(|item| item.into()).collect(),
            continuation_token: value.continuation_token,
        }
    }
}

#[derive(Default)]
pub enum WireExecuteInvocationKind {
    #[default]
    Success,
    Reverted,
}
#[derive(Default)]
pub struct WireExecuteInvocation {
    pub kind: WireExecuteInvocationKind,
    pub success: Option<WireFunctionInvocation>,
    pub reverted: Option<WireRevertedInvocation>,
}
impl From<rpc::ExecuteInvocation> for WireExecuteInvocation {
    fn from(value: rpc::ExecuteInvocation) -> Self {
        match value {
            rpc::ExecuteInvocation::Success(value) => Self {
                kind: WireExecuteInvocationKind::Success,
                success: Some(value.into()),
                ..Self::default()
            },
            rpc::ExecuteInvocation::Reverted(value) => Self {
                kind: WireExecuteInvocationKind::Reverted,
                reverted: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireExecutionResources {
    pub l1_gas: u64,
    pub l1_data_gas: u64,
    pub l2_gas: u64,
}
impl From<rpc::ExecutionResources> for WireExecutionResources {
    fn from(value: rpc::ExecutionResources) -> Self {
        Self {
            l1_gas: value.l1_gas,
            l1_data_gas: value.l1_data_gas,
            l2_gas: value.l2_gas,
        }
    }
}

#[derive(Default)]
pub enum WireExecutionResultKind {
    #[default]
    Succeeded,
    Reverted,
}
#[derive(Default)]
pub struct WireExecutionResult {
    pub kind: WireExecutionResultKind,
    pub reverted: Option<WireExecutionResultReverted>,
}
pub struct WireExecutionResultReverted {
    pub reason: String,
}
impl From<rpc::ExecutionResult> for WireExecutionResult {
    fn from(value: rpc::ExecutionResult) -> Self {
        match value {
            rpc::ExecutionResult::Succeeded => Self {
                kind: WireExecutionResultKind::Succeeded,
                ..Self::default()
            },
            rpc::ExecutionResult::Reverted { reason } => Self {
                kind: WireExecutionResultKind::Reverted,
                reverted: Some(WireExecutionResultReverted { reason }),
            },
        }
    }
}

pub struct WireFeePayment {
    pub amount: Vec<u8>,
    pub unit: WirePriceUnit,
}
impl From<rpc::FeePayment> for WireFeePayment {
    fn from(value: rpc::FeePayment) -> Self {
        Self {
            amount: value.amount.to_bytes_be().to_vec(),
            unit: value.unit.into(),
        }
    }
}

pub struct WireFlattenedSierraClass {
    pub sierra_program: Vec<Vec<u8>>,
    pub contract_class_version: String,
    pub entry_points_by_type: WireEntryPointsByType,
    pub abi: String,
}
impl From<rpc::FlattenedSierraClass> for WireFlattenedSierraClass {
    fn from(value: rpc::FlattenedSierraClass) -> Self {
        Self {
            sierra_program: value
                .sierra_program
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            contract_class_version: value.contract_class_version,
            entry_points_by_type: value.entry_points_by_type.into(),
            abi: value.abi,
        }
    }
}

pub struct WireFunctionInvocation {
    pub contract_address: Vec<u8>,
    pub entry_point_selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
    pub caller_address: Vec<u8>,
    pub class_hash: Vec<u8>,
    pub entry_point_type: WireEntryPointType,
    pub call_type: WireCallType,
    pub result: Vec<Vec<u8>>,
    pub calls: Vec<WireFunctionInvocation>,
    pub events: Vec<WireOrderedEvent>,
    pub messages: Vec<WireOrderedMessage>,
    pub execution_resources: WireInnerCallExecutionResources,
    pub is_reverted: bool,
}
impl From<rpc::FunctionInvocation> for WireFunctionInvocation {
    fn from(value: rpc::FunctionInvocation) -> Self {
        Self {
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            entry_point_selector: value.entry_point_selector.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            caller_address: value.caller_address.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            entry_point_type: value.entry_point_type.into(),
            call_type: value.call_type.into(),
            result: value
                .result
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            calls: value.calls.into_iter().map(|item| item.into()).collect(),
            events: value.events.into_iter().map(|item| item.into()).collect(),
            messages: value.messages.into_iter().map(|item| item.into()).collect(),
            execution_resources: value.execution_resources.into(),
            is_reverted: value.is_reverted,
        }
    }
}

pub enum WireFunctionStateMutability {
    View,
}
impl From<rpc::FunctionStateMutability> for WireFunctionStateMutability {
    fn from(value: rpc::FunctionStateMutability) -> Self {
        match value {
            rpc::FunctionStateMutability::View => Self::View,
        }
    }
}

#[derive(Default)]
pub enum WireGetStorageAtResultKind {
    #[default]
    Value,
    ValueWithMetadata,
}
#[derive(Default)]
pub struct WireGetStorageAtResult {
    pub kind: WireGetStorageAtResultKind,
    pub value: Option<Vec<u8>>,
    pub value_with_metadata: Option<WireStorageResult>,
}
impl From<rpc::GetStorageAtResult> for WireGetStorageAtResult {
    fn from(value: rpc::GetStorageAtResult) -> Self {
        match value {
            rpc::GetStorageAtResult::Value(value) => Self {
                kind: WireGetStorageAtResultKind::Value,
                value: Some(value.to_bytes_be().to_vec()),
                ..Self::default()
            },
            rpc::GetStorageAtResult::ValueWithMetadata(value) => Self {
                kind: WireGetStorageAtResultKind::ValueWithMetadata,
                value_with_metadata: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireGlobalRoots {
    pub contracts_tree_root: Vec<u8>,
    pub classes_tree_root: Vec<u8>,
    pub block_hash: Vec<u8>,
}
impl From<rpc::GlobalRoots> for WireGlobalRoots {
    fn from(value: rpc::GlobalRoots) -> Self {
        Self {
            contracts_tree_root: value.contracts_tree_root.to_bytes_be().to_vec(),
            classes_tree_root: value.classes_tree_root.to_bytes_be().to_vec(),
            block_hash: value.block_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireInitialReads {
    pub storage: Option<Vec<WireInitialReadsStorageEntry>>,
    pub nonces: Option<Vec<WireInitialReadsNonceEntry>>,
    pub class_hashes: Option<Vec<WireInitialReadsClassHashEntry>>,
    pub declared_contracts: Option<Vec<WireInitialReadsDeclaredContractEntry>>,
}
impl From<rpc::InitialReads> for WireInitialReads {
    fn from(value: rpc::InitialReads) -> Self {
        Self {
            storage: value
                .storage
                .map(|item| item.into_iter().map(|item| item.into()).collect()),
            nonces: value
                .nonces
                .map(|item| item.into_iter().map(|item| item.into()).collect()),
            class_hashes: value
                .class_hashes
                .map(|item| item.into_iter().map(|item| item.into()).collect()),
            declared_contracts: value
                .declared_contracts
                .map(|item| item.into_iter().map(|item| item.into()).collect()),
        }
    }
}

pub struct WireInitialReadsClassHashEntry {
    pub contract_address: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::InitialReadsClassHashEntry> for WireInitialReadsClassHashEntry {
    fn from(value: rpc::InitialReadsClassHashEntry) -> Self {
        Self {
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireInitialReadsDeclaredContractEntry {
    pub class_hash: Vec<u8>,
    pub is_declared: bool,
}
impl From<rpc::InitialReadsDeclaredContractEntry> for WireInitialReadsDeclaredContractEntry {
    fn from(value: rpc::InitialReadsDeclaredContractEntry) -> Self {
        Self {
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            is_declared: value.is_declared,
        }
    }
}

pub struct WireInitialReadsNonceEntry {
    pub contract_address: Vec<u8>,
    pub nonce: Vec<u8>,
}
impl From<rpc::InitialReadsNonceEntry> for WireInitialReadsNonceEntry {
    fn from(value: rpc::InitialReadsNonceEntry) -> Self {
        Self {
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            nonce: value.nonce.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireInitialReadsStorageEntry {
    pub contract_address: Vec<u8>,
    pub key: String,
    pub value: Vec<u8>,
}
impl From<rpc::InitialReadsStorageEntry> for WireInitialReadsStorageEntry {
    fn from(value: rpc::InitialReadsStorageEntry) -> Self {
        Self {
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            key: value.key.0,
            value: value.value.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireInnerCallExecutionResources {
    pub l1_gas: u64,
    pub l2_gas: u64,
}
impl From<rpc::InnerCallExecutionResources> for WireInnerCallExecutionResources {
    fn from(value: rpc::InnerCallExecutionResources) -> Self {
        Self {
            l1_gas: value.l1_gas,
            l2_gas: value.l2_gas,
        }
    }
}

#[derive(Default)]
pub enum WireInvokeTransactionKind {
    #[default]
    V0,
    V1,
    V3,
}
#[derive(Default)]
pub struct WireInvokeTransaction {
    pub kind: WireInvokeTransactionKind,
    pub v0: Option<WireInvokeTransactionV0>,
    pub v1: Option<WireInvokeTransactionV1>,
    pub v3: Option<WireInvokeTransactionV3>,
}
impl From<rpc::InvokeTransaction> for WireInvokeTransaction {
    fn from(value: rpc::InvokeTransaction) -> Self {
        match value {
            rpc::InvokeTransaction::V0(value) => Self {
                kind: WireInvokeTransactionKind::V0,
                v0: Some(value.into()),
                ..Self::default()
            },
            rpc::InvokeTransaction::V1(value) => Self {
                kind: WireInvokeTransactionKind::V1,
                v1: Some(value.into()),
                ..Self::default()
            },
            rpc::InvokeTransaction::V3(value) => Self {
                kind: WireInvokeTransactionKind::V3,
                v3: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireInvokeTransactionContentKind {
    #[default]
    V0,
    V1,
    V3,
}
#[derive(Default)]
pub struct WireInvokeTransactionContent {
    pub kind: WireInvokeTransactionContentKind,
    pub v0: Option<WireInvokeTransactionV0Content>,
    pub v1: Option<WireInvokeTransactionV1Content>,
    pub v3: Option<WireInvokeTransactionV3Content>,
}
impl From<rpc::InvokeTransactionContent> for WireInvokeTransactionContent {
    fn from(value: rpc::InvokeTransactionContent) -> Self {
        match value {
            rpc::InvokeTransactionContent::V0(value) => Self {
                kind: WireInvokeTransactionContentKind::V0,
                v0: Some(value.into()),
                ..Self::default()
            },
            rpc::InvokeTransactionContent::V1(value) => Self {
                kind: WireInvokeTransactionContentKind::V1,
                v1: Some(value.into()),
                ..Self::default()
            },
            rpc::InvokeTransactionContent::V3(value) => Self {
                kind: WireInvokeTransactionContentKind::V3,
                v3: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireInvokeTransactionReceipt {
    pub transaction_hash: Vec<u8>,
    pub actual_fee: WireFeePayment,
    pub finality_status: WireTransactionFinalityStatus,
    pub messages_sent: Vec<WireMsgToL1>,
    pub events: Vec<WireEvent>,
    pub execution_resources: WireExecutionResources,
    pub execution_result: WireExecutionResult,
}
impl From<rpc::InvokeTransactionReceipt> for WireInvokeTransactionReceipt {
    fn from(value: rpc::InvokeTransactionReceipt) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            actual_fee: value.actual_fee.into(),
            finality_status: value.finality_status.into(),
            messages_sent: value
                .messages_sent
                .into_iter()
                .map(|item| item.into())
                .collect(),
            events: value.events.into_iter().map(|item| item.into()).collect(),
            execution_resources: value.execution_resources.into(),
            execution_result: value.execution_result.into(),
        }
    }
}

pub struct WireInvokeTransactionTrace {
    pub validate_invocation: Option<WireFunctionInvocation>,
    pub execute_invocation: WireExecuteInvocation,
    pub fee_transfer_invocation: Option<WireFunctionInvocation>,
    pub state_diff: Option<WireStateDiff>,
    pub execution_resources: WireExecutionResources,
}
impl From<rpc::InvokeTransactionTrace> for WireInvokeTransactionTrace {
    fn from(value: rpc::InvokeTransactionTrace) -> Self {
        Self {
            validate_invocation: value.validate_invocation.map(|item| item.into()),
            execute_invocation: value.execute_invocation.into(),
            fee_transfer_invocation: value.fee_transfer_invocation.map(|item| item.into()),
            state_diff: value.state_diff.map(|item| item.into()),
            execution_resources: value.execution_resources.into(),
        }
    }
}

pub struct WireInvokeTransactionV0 {
    pub transaction_hash: Vec<u8>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub contract_address: Vec<u8>,
    pub entry_point_selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
}
impl From<rpc::InvokeTransactionV0> for WireInvokeTransactionV0 {
    fn from(value: rpc::InvokeTransactionV0) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            entry_point_selector: value.entry_point_selector.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireInvokeTransactionV0Content {
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub contract_address: Vec<u8>,
    pub entry_point_selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
}
impl From<rpc::InvokeTransactionV0Content> for WireInvokeTransactionV0Content {
    fn from(value: rpc::InvokeTransactionV0Content) -> Self {
        Self {
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            entry_point_selector: value.entry_point_selector.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireInvokeTransactionV1 {
    pub transaction_hash: Vec<u8>,
    pub sender_address: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
}
impl From<rpc::InvokeTransactionV1> for WireInvokeTransactionV1 {
    fn from(value: rpc::InvokeTransactionV1) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireInvokeTransactionV1Content {
    pub sender_address: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
    pub max_fee: Vec<u8>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
}
impl From<rpc::InvokeTransactionV1Content> for WireInvokeTransactionV1Content {
    fn from(value: rpc::InvokeTransactionV1Content) -> Self {
        Self {
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            max_fee: value.max_fee.to_bytes_be().to_vec(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireInvokeTransactionV3 {
    pub transaction_hash: Vec<u8>,
    pub sender_address: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<Vec<u8>>,
    pub account_deployment_data: Vec<Vec<u8>>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
    pub proof_facts: Option<Vec<Vec<u8>>>,
}
impl From<rpc::InvokeTransactionV3> for WireInvokeTransactionV3 {
    fn from(value: rpc::InvokeTransactionV3) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            resource_bounds: value.resource_bounds.into(),
            tip: value.tip,
            paymaster_data: value
                .paymaster_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            account_deployment_data: value
                .account_deployment_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce_data_availability_mode: value.nonce_data_availability_mode.into(),
            fee_data_availability_mode: value.fee_data_availability_mode.into(),
            proof_facts: value.proof_facts.map(|item| {
                item.into_iter()
                    .map(|item| item.to_bytes_be().to_vec())
                    .collect()
            }),
        }
    }
}

pub struct WireInvokeTransactionV3Content {
    pub sender_address: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
    pub signature: Vec<Vec<u8>>,
    pub nonce: Vec<u8>,
    pub resource_bounds: WireResourceBoundsMapping,
    pub tip: u64,
    pub paymaster_data: Vec<Vec<u8>>,
    pub account_deployment_data: Vec<Vec<u8>>,
    pub nonce_data_availability_mode: WireDataAvailabilityMode,
    pub fee_data_availability_mode: WireDataAvailabilityMode,
    pub proof_facts: Option<Vec<Vec<u8>>>,
}
impl From<rpc::InvokeTransactionV3Content> for WireInvokeTransactionV3Content {
    fn from(value: rpc::InvokeTransactionV3Content) -> Self {
        Self {
            sender_address: value.sender_address.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            signature: value
                .signature
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce: value.nonce.to_bytes_be().to_vec(),
            resource_bounds: value.resource_bounds.into(),
            tip: value.tip,
            paymaster_data: value
                .paymaster_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            account_deployment_data: value
                .account_deployment_data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            nonce_data_availability_mode: value.nonce_data_availability_mode.into(),
            fee_data_availability_mode: value.fee_data_availability_mode.into(),
            proof_facts: value.proof_facts.map(|item| {
                item.into_iter()
                    .map(|item| item.to_bytes_be().to_vec())
                    .collect()
            }),
        }
    }
}

pub enum WireL1DataAvailabilityMode {
    Blob,
    Calldata,
}
impl From<rpc::L1DataAvailabilityMode> for WireL1DataAvailabilityMode {
    fn from(value: rpc::L1DataAvailabilityMode) -> Self {
        match value {
            rpc::L1DataAvailabilityMode::Blob => Self::Blob,
            rpc::L1DataAvailabilityMode::Calldata => Self::Calldata,
        }
    }
}

pub struct WireL1HandlerTransaction {
    pub transaction_hash: Vec<u8>,
    pub version: Vec<u8>,
    pub nonce: u64,
    pub contract_address: Vec<u8>,
    pub entry_point_selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
}
impl From<rpc::L1HandlerTransaction> for WireL1HandlerTransaction {
    fn from(value: rpc::L1HandlerTransaction) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            version: value.version.to_bytes_be().to_vec(),
            nonce: value.nonce,
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            entry_point_selector: value.entry_point_selector.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireL1HandlerTransactionContent {
    pub version: Vec<u8>,
    pub nonce: u64,
    pub contract_address: Vec<u8>,
    pub entry_point_selector: Vec<u8>,
    pub calldata: Vec<Vec<u8>>,
}
impl From<rpc::L1HandlerTransactionContent> for WireL1HandlerTransactionContent {
    fn from(value: rpc::L1HandlerTransactionContent) -> Self {
        Self {
            version: value.version.to_bytes_be().to_vec(),
            nonce: value.nonce,
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            entry_point_selector: value.entry_point_selector.to_bytes_be().to_vec(),
            calldata: value
                .calldata
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireL1HandlerTransactionReceipt {
    pub message_hash: Vec<u8>,
    pub transaction_hash: Vec<u8>,
    pub actual_fee: WireFeePayment,
    pub finality_status: WireTransactionFinalityStatus,
    pub messages_sent: Vec<WireMsgToL1>,
    pub events: Vec<WireEvent>,
    pub execution_resources: WireExecutionResources,
    pub execution_result: WireExecutionResult,
}
impl From<rpc::L1HandlerTransactionReceipt> for WireL1HandlerTransactionReceipt {
    fn from(value: rpc::L1HandlerTransactionReceipt) -> Self {
        Self {
            message_hash: value.message_hash.as_bytes().to_vec(),
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            actual_fee: value.actual_fee.into(),
            finality_status: value.finality_status.into(),
            messages_sent: value
                .messages_sent
                .into_iter()
                .map(|item| item.into())
                .collect(),
            events: value.events.into_iter().map(|item| item.into()).collect(),
            execution_resources: value.execution_resources.into(),
            execution_result: value.execution_result.into(),
        }
    }
}

pub struct WireL1HandlerTransactionTrace {
    pub function_invocation: WireExecuteInvocation,
    pub state_diff: Option<WireStateDiff>,
    pub execution_resources: WireExecutionResources,
}
impl From<rpc::L1HandlerTransactionTrace> for WireL1HandlerTransactionTrace {
    fn from(value: rpc::L1HandlerTransactionTrace) -> Self {
        Self {
            function_invocation: value.function_invocation.into(),
            state_diff: value.state_diff.map(|item| item.into()),
            execution_resources: value.execution_resources.into(),
        }
    }
}

#[derive(Default)]
pub enum WireLegacyContractAbiEntryKind {
    #[default]
    Function,
    Event,
    Struct,
}
#[derive(Default)]
pub struct WireLegacyContractAbiEntry {
    pub kind: WireLegacyContractAbiEntryKind,
    pub function: Option<WireLegacyFunctionAbiEntry>,
    pub event: Option<WireLegacyEventAbiEntry>,
    pub entry_struct: Option<WireLegacyStructAbiEntry>,
}
impl From<rpc::LegacyContractAbiEntry> for WireLegacyContractAbiEntry {
    fn from(value: rpc::LegacyContractAbiEntry) -> Self {
        match value {
            rpc::LegacyContractAbiEntry::Function(value) => Self {
                kind: WireLegacyContractAbiEntryKind::Function,
                function: Some(value.into()),
                ..Self::default()
            },
            rpc::LegacyContractAbiEntry::Event(value) => Self {
                kind: WireLegacyContractAbiEntryKind::Event,
                event: Some(value.into()),
                ..Self::default()
            },
            rpc::LegacyContractAbiEntry::Struct(value) => Self {
                kind: WireLegacyContractAbiEntryKind::Struct,
                entry_struct: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireLegacyContractEntryPoint {
    pub offset: u64,
    pub selector: Vec<u8>,
}
impl From<rpc::LegacyContractEntryPoint> for WireLegacyContractEntryPoint {
    fn from(value: rpc::LegacyContractEntryPoint) -> Self {
        Self {
            offset: value.offset,
            selector: value.selector.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireLegacyEntryPointsByType {
    pub constructor: Vec<WireLegacyContractEntryPoint>,
    pub external: Vec<WireLegacyContractEntryPoint>,
    pub l1_handler: Vec<WireLegacyContractEntryPoint>,
}
impl From<rpc::LegacyEntryPointsByType> for WireLegacyEntryPointsByType {
    fn from(value: rpc::LegacyEntryPointsByType) -> Self {
        Self {
            constructor: value
                .constructor
                .into_iter()
                .map(|item| item.into())
                .collect(),
            external: value.external.into_iter().map(|item| item.into()).collect(),
            l1_handler: value
                .l1_handler
                .into_iter()
                .map(|item| item.into())
                .collect(),
        }
    }
}

pub struct WireLegacyEventAbiEntry {
    pub abi_type: WireLegacyEventAbiType,
    pub name: String,
    pub keys: Vec<WireLegacyTypedParameter>,
    pub data: Vec<WireLegacyTypedParameter>,
}
impl From<rpc::LegacyEventAbiEntry> for WireLegacyEventAbiEntry {
    fn from(value: rpc::LegacyEventAbiEntry) -> Self {
        Self {
            abi_type: value.r#type.into(),
            name: value.name,
            keys: value.keys.into_iter().map(|item| item.into()).collect(),
            data: value.data.into_iter().map(|item| item.into()).collect(),
        }
    }
}

pub enum WireLegacyEventAbiType {
    Event,
}
impl From<rpc::LegacyEventAbiType> for WireLegacyEventAbiType {
    fn from(value: rpc::LegacyEventAbiType) -> Self {
        match value {
            rpc::LegacyEventAbiType::Event => Self::Event,
        }
    }
}

pub struct WireLegacyFunctionAbiEntry {
    pub abi_type: WireLegacyFunctionAbiType,
    pub name: String,
    pub inputs: Vec<WireLegacyTypedParameter>,
    pub outputs: Vec<WireLegacyTypedParameter>,
    pub state_mutability: Option<WireFunctionStateMutability>,
}
impl From<rpc::LegacyFunctionAbiEntry> for WireLegacyFunctionAbiEntry {
    fn from(value: rpc::LegacyFunctionAbiEntry) -> Self {
        Self {
            abi_type: value.r#type.into(),
            name: value.name,
            inputs: value.inputs.into_iter().map(|item| item.into()).collect(),
            outputs: value.outputs.into_iter().map(|item| item.into()).collect(),
            state_mutability: value.state_mutability.map(|item| item.into()),
        }
    }
}

pub enum WireLegacyFunctionAbiType {
    Function,
    L1Handler,
    Constructor,
}
impl From<rpc::LegacyFunctionAbiType> for WireLegacyFunctionAbiType {
    fn from(value: rpc::LegacyFunctionAbiType) -> Self {
        match value {
            rpc::LegacyFunctionAbiType::Function => Self::Function,
            rpc::LegacyFunctionAbiType::L1Handler => Self::L1Handler,
            rpc::LegacyFunctionAbiType::Constructor => Self::Constructor,
        }
    }
}

pub struct WireLegacyStructAbiEntry {
    pub abi_type: WireLegacyStructAbiType,
    pub name: String,
    pub size: u64,
    pub members: Vec<WireLegacyStructMember>,
}
impl From<rpc::LegacyStructAbiEntry> for WireLegacyStructAbiEntry {
    fn from(value: rpc::LegacyStructAbiEntry) -> Self {
        Self {
            abi_type: value.r#type.into(),
            name: value.name,
            size: value.size,
            members: value.members.into_iter().map(|item| item.into()).collect(),
        }
    }
}

pub enum WireLegacyStructAbiType {
    Struct,
}
impl From<rpc::LegacyStructAbiType> for WireLegacyStructAbiType {
    fn from(value: rpc::LegacyStructAbiType) -> Self {
        match value {
            rpc::LegacyStructAbiType::Struct => Self::Struct,
        }
    }
}

pub struct WireLegacyStructMember {
    pub name: String,
    pub abi_type: String,
    pub offset: u64,
}
impl From<rpc::LegacyStructMember> for WireLegacyStructMember {
    fn from(value: rpc::LegacyStructMember) -> Self {
        Self {
            name: value.name,
            abi_type: value.r#type,
            offset: value.offset,
        }
    }
}

pub struct WireLegacyTypedParameter {
    pub name: String,
    pub abi_type: String,
}
impl From<rpc::LegacyTypedParameter> for WireLegacyTypedParameter {
    fn from(value: rpc::LegacyTypedParameter) -> Self {
        Self {
            name: value.name,
            abi_type: value.r#type,
        }
    }
}

#[derive(Default)]
pub enum WireMaybePreConfirmedBlockWithReceiptsKind {
    #[default]
    Block,
    PreConfirmedBlock,
}
#[derive(Default)]
pub struct WireMaybePreConfirmedBlockWithReceipts {
    pub kind: WireMaybePreConfirmedBlockWithReceiptsKind,
    pub block: Option<WireBlockWithReceipts>,
    pub pre_confirmed_block: Option<WirePreConfirmedBlockWithReceipts>,
}
impl From<rpc::MaybePreConfirmedBlockWithReceipts> for WireMaybePreConfirmedBlockWithReceipts {
    fn from(value: rpc::MaybePreConfirmedBlockWithReceipts) -> Self {
        match value {
            rpc::MaybePreConfirmedBlockWithReceipts::Block(value) => Self {
                kind: WireMaybePreConfirmedBlockWithReceiptsKind::Block,
                block: Some(value.into()),
                ..Self::default()
            },
            rpc::MaybePreConfirmedBlockWithReceipts::PreConfirmedBlock(value) => Self {
                kind: WireMaybePreConfirmedBlockWithReceiptsKind::PreConfirmedBlock,
                pre_confirmed_block: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireMaybePreConfirmedBlockWithTxHashesKind {
    #[default]
    Block,
    PreConfirmedBlock,
}
#[derive(Default)]
pub struct WireMaybePreConfirmedBlockWithTxHashes {
    pub kind: WireMaybePreConfirmedBlockWithTxHashesKind,
    pub block: Option<WireBlockWithTxHashes>,
    pub pre_confirmed_block: Option<WirePreConfirmedBlockWithTxHashes>,
}
impl From<rpc::MaybePreConfirmedBlockWithTxHashes> for WireMaybePreConfirmedBlockWithTxHashes {
    fn from(value: rpc::MaybePreConfirmedBlockWithTxHashes) -> Self {
        match value {
            rpc::MaybePreConfirmedBlockWithTxHashes::Block(value) => Self {
                kind: WireMaybePreConfirmedBlockWithTxHashesKind::Block,
                block: Some(value.into()),
                ..Self::default()
            },
            rpc::MaybePreConfirmedBlockWithTxHashes::PreConfirmedBlock(value) => Self {
                kind: WireMaybePreConfirmedBlockWithTxHashesKind::PreConfirmedBlock,
                pre_confirmed_block: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireMaybePreConfirmedBlockWithTxsKind {
    #[default]
    Block,
    PreConfirmedBlock,
}
#[derive(Default)]
pub struct WireMaybePreConfirmedBlockWithTxs {
    pub kind: WireMaybePreConfirmedBlockWithTxsKind,
    pub block: Option<WireBlockWithTxs>,
    pub pre_confirmed_block: Option<WirePreConfirmedBlockWithTxs>,
}
impl From<rpc::MaybePreConfirmedBlockWithTxs> for WireMaybePreConfirmedBlockWithTxs {
    fn from(value: rpc::MaybePreConfirmedBlockWithTxs) -> Self {
        match value {
            rpc::MaybePreConfirmedBlockWithTxs::Block(value) => Self {
                kind: WireMaybePreConfirmedBlockWithTxsKind::Block,
                block: Some(value.into()),
                ..Self::default()
            },
            rpc::MaybePreConfirmedBlockWithTxs::PreConfirmedBlock(value) => Self {
                kind: WireMaybePreConfirmedBlockWithTxsKind::PreConfirmedBlock,
                pre_confirmed_block: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireMaybePreConfirmedStateUpdateKind {
    #[default]
    Update,
    PreConfirmedUpdate,
}
#[derive(Default)]
pub struct WireMaybePreConfirmedStateUpdate {
    pub kind: WireMaybePreConfirmedStateUpdateKind,
    pub update: Option<WireStateUpdate>,
    pub pre_confirmed_update: Option<WirePreConfirmedStateUpdate>,
}
impl From<rpc::MaybePreConfirmedStateUpdate> for WireMaybePreConfirmedStateUpdate {
    fn from(value: rpc::MaybePreConfirmedStateUpdate) -> Self {
        match value {
            rpc::MaybePreConfirmedStateUpdate::Update(value) => Self {
                kind: WireMaybePreConfirmedStateUpdateKind::Update,
                update: Some(value.into()),
                ..Self::default()
            },
            rpc::MaybePreConfirmedStateUpdate::PreConfirmedUpdate(value) => Self {
                kind: WireMaybePreConfirmedStateUpdateKind::PreConfirmedUpdate,
                pre_confirmed_update: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireMerkleNodeKind {
    #[default]
    BinaryNode,
    EdgeNode,
}
#[derive(Default)]
pub struct WireMerkleNode {
    pub kind: WireMerkleNodeKind,
    pub binary_node: Option<WireBinaryNode>,
    pub edge_node: Option<WireEdgeNode>,
}
impl From<rpc::MerkleNode> for WireMerkleNode {
    fn from(value: rpc::MerkleNode) -> Self {
        match value {
            rpc::MerkleNode::BinaryNode(value) => Self {
                kind: WireMerkleNodeKind::BinaryNode,
                binary_node: Some(value.into()),
                ..Self::default()
            },
            rpc::MerkleNode::EdgeNode(value) => Self {
                kind: WireMerkleNodeKind::EdgeNode,
                edge_node: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireMessageStatus {
    pub transaction_hash: Vec<u8>,
    pub finality_status: WireTransactionFinalityStatus,
    pub execution_result: WireExecutionResult,
}
impl From<rpc::MessageStatus> for WireMessageStatus {
    fn from(value: rpc::MessageStatus) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            finality_status: value.finality_status.into(),
            execution_result: value.execution_result.into(),
        }
    }
}

pub struct WireMigratedCompiledClassItem {
    pub class_hash: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
}
impl From<rpc::MigratedCompiledClassItem> for WireMigratedCompiledClassItem {
    fn from(value: rpc::MigratedCompiledClassItem) -> Self {
        Self {
            class_hash: value.class_hash.to_bytes_be().to_vec(),
            compiled_class_hash: value.compiled_class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireMsgToL1 {
    pub from_address: Vec<u8>,
    pub to_address: Vec<u8>,
    pub payload: Vec<Vec<u8>>,
}
impl From<rpc::MsgToL1> for WireMsgToL1 {
    fn from(value: rpc::MsgToL1) -> Self {
        Self {
            from_address: value.from_address.to_bytes_be().to_vec(),
            to_address: value.to_address.to_bytes_be().to_vec(),
            payload: value
                .payload
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireNonceUpdate {
    pub contract_address: Vec<u8>,
    pub nonce: Vec<u8>,
}
impl From<rpc::NonceUpdate> for WireNonceUpdate {
    fn from(value: rpc::NonceUpdate) -> Self {
        Self {
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            nonce: value.nonce.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireOrderedEvent {
    pub order: u64,
    pub keys: Vec<Vec<u8>>,
    pub data: Vec<Vec<u8>>,
}
impl From<rpc::OrderedEvent> for WireOrderedEvent {
    fn from(value: rpc::OrderedEvent) -> Self {
        Self {
            order: value.order,
            keys: value
                .keys
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            data: value
                .data
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WireOrderedMessage {
    pub order: u64,
    pub from_address: Vec<u8>,
    pub to_address: Vec<u8>,
    pub payload: Vec<Vec<u8>>,
}
impl From<rpc::OrderedMessage> for WireOrderedMessage {
    fn from(value: rpc::OrderedMessage) -> Self {
        Self {
            order: value.order,
            from_address: value.from_address.to_bytes_be().to_vec(),
            to_address: value.to_address.to_bytes_be().to_vec(),
            payload: value
                .payload
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
        }
    }
}

pub struct WirePreConfirmedBlockWithReceipts {
    pub transactions: Vec<WireTransactionWithReceipt>,
    pub block_number: u64,
    pub timestamp: u64,
    pub sequencer_address: Vec<u8>,
    pub l1_gas_price: WireResourcePrice,
    pub l2_gas_price: WireResourcePrice,
    pub l1_data_gas_price: WireResourcePrice,
    pub l1_da_mode: WireL1DataAvailabilityMode,
    pub starknet_version: String,
}
impl From<rpc::PreConfirmedBlockWithReceipts> for WirePreConfirmedBlockWithReceipts {
    fn from(value: rpc::PreConfirmedBlockWithReceipts) -> Self {
        Self {
            transactions: value
                .transactions
                .into_iter()
                .map(|item| item.into())
                .collect(),
            block_number: value.block_number,
            timestamp: value.timestamp,
            sequencer_address: value.sequencer_address.to_bytes_be().to_vec(),
            l1_gas_price: value.l1_gas_price.into(),
            l2_gas_price: value.l2_gas_price.into(),
            l1_data_gas_price: value.l1_data_gas_price.into(),
            l1_da_mode: value.l1_da_mode.into(),
            starknet_version: value.starknet_version,
        }
    }
}

pub struct WirePreConfirmedBlockWithTxHashes {
    pub transactions: Vec<Vec<u8>>,
    pub block_number: u64,
    pub timestamp: u64,
    pub sequencer_address: Vec<u8>,
    pub l1_gas_price: WireResourcePrice,
    pub l2_gas_price: WireResourcePrice,
    pub l1_data_gas_price: WireResourcePrice,
    pub l1_da_mode: WireL1DataAvailabilityMode,
    pub starknet_version: String,
}
impl From<rpc::PreConfirmedBlockWithTxHashes> for WirePreConfirmedBlockWithTxHashes {
    fn from(value: rpc::PreConfirmedBlockWithTxHashes) -> Self {
        Self {
            transactions: value
                .transactions
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            block_number: value.block_number,
            timestamp: value.timestamp,
            sequencer_address: value.sequencer_address.to_bytes_be().to_vec(),
            l1_gas_price: value.l1_gas_price.into(),
            l2_gas_price: value.l2_gas_price.into(),
            l1_data_gas_price: value.l1_data_gas_price.into(),
            l1_da_mode: value.l1_da_mode.into(),
            starknet_version: value.starknet_version,
        }
    }
}

pub struct WirePreConfirmedBlockWithTxs {
    pub transactions: Vec<WireTransaction>,
    pub block_number: u64,
    pub timestamp: u64,
    pub sequencer_address: Vec<u8>,
    pub l1_gas_price: WireResourcePrice,
    pub l2_gas_price: WireResourcePrice,
    pub l1_data_gas_price: WireResourcePrice,
    pub l1_da_mode: WireL1DataAvailabilityMode,
    pub starknet_version: String,
}
impl From<rpc::PreConfirmedBlockWithTxs> for WirePreConfirmedBlockWithTxs {
    fn from(value: rpc::PreConfirmedBlockWithTxs) -> Self {
        Self {
            transactions: value
                .transactions
                .into_iter()
                .map(|item| item.into())
                .collect(),
            block_number: value.block_number,
            timestamp: value.timestamp,
            sequencer_address: value.sequencer_address.to_bytes_be().to_vec(),
            l1_gas_price: value.l1_gas_price.into(),
            l2_gas_price: value.l2_gas_price.into(),
            l1_data_gas_price: value.l1_data_gas_price.into(),
            l1_da_mode: value.l1_da_mode.into(),
            starknet_version: value.starknet_version,
        }
    }
}

pub struct WirePreConfirmedStateUpdate {
    pub old_root: Option<Vec<u8>>,
    pub state_diff: WireStateDiff,
}
impl From<rpc::PreConfirmedStateUpdate> for WirePreConfirmedStateUpdate {
    fn from(value: rpc::PreConfirmedStateUpdate) -> Self {
        Self {
            old_root: value.old_root.map(|item| item.to_bytes_be().to_vec()),
            state_diff: value.state_diff.into(),
        }
    }
}

pub enum WirePriceUnit {
    Wei,
    Fri,
}
impl From<rpc::PriceUnit> for WirePriceUnit {
    fn from(value: rpc::PriceUnit) -> Self {
        match value {
            rpc::PriceUnit::Wei => Self::Wei,
            rpc::PriceUnit::Fri => Self::Fri,
        }
    }
}

#[derive(Default)]
pub enum WireReceiptBlockKind {
    #[default]
    PreConfirmed,
    Block,
}
#[derive(Default)]
pub struct WireReceiptBlock {
    pub kind: WireReceiptBlockKind,
    pub pre_confirmed: Option<WireReceiptBlockPreConfirmed>,
    pub block: Option<WireReceiptBlockBlock>,
}
pub struct WireReceiptBlockPreConfirmed {
    pub block_number: u64,
}
pub struct WireReceiptBlockBlock {
    pub block_hash: Vec<u8>,
    pub block_number: u64,
}
impl From<rpc::ReceiptBlock> for WireReceiptBlock {
    fn from(value: rpc::ReceiptBlock) -> Self {
        match value {
            rpc::ReceiptBlock::PreConfirmed { block_number } => Self {
                kind: WireReceiptBlockKind::PreConfirmed,
                pre_confirmed: Some(WireReceiptBlockPreConfirmed { block_number }),
                ..Self::default()
            },
            rpc::ReceiptBlock::Block {
                block_hash,
                block_number,
            } => Self {
                kind: WireReceiptBlockKind::Block,
                block: Some(WireReceiptBlockBlock {
                    block_hash: block_hash.to_bytes_be().to_vec(),
                    block_number,
                }),
                ..Self::default()
            },
        }
    }
}

pub struct WireReplacedClassItem {
    pub contract_address: Vec<u8>,
    pub class_hash: Vec<u8>,
}
impl From<rpc::ReplacedClassItem> for WireReplacedClassItem {
    fn from(value: rpc::ReplacedClassItem) -> Self {
        Self {
            contract_address: value.contract_address.to_bytes_be().to_vec(),
            class_hash: value.class_hash.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireResourceBounds {
    pub max_amount: u64,
    pub max_price_per_unit: Vec<u8>,
}
impl From<rpc::ResourceBounds> for WireResourceBounds {
    fn from(value: rpc::ResourceBounds) -> Self {
        Self {
            max_amount: value.max_amount,
            max_price_per_unit: value.max_price_per_unit.to_be_bytes().to_vec(),
        }
    }
}

pub struct WireResourceBoundsMapping {
    pub l1_gas: WireResourceBounds,
    pub l1_data_gas: WireResourceBounds,
    pub l2_gas: WireResourceBounds,
}
impl From<rpc::ResourceBoundsMapping> for WireResourceBoundsMapping {
    fn from(value: rpc::ResourceBoundsMapping) -> Self {
        Self {
            l1_gas: value.l1_gas.into(),
            l1_data_gas: value.l1_data_gas.into(),
            l2_gas: value.l2_gas.into(),
        }
    }
}

pub struct WireResourcePrice {
    pub price_in_fri: Vec<u8>,
    pub price_in_wei: Vec<u8>,
}
impl From<rpc::ResourcePrice> for WireResourcePrice {
    fn from(value: rpc::ResourcePrice) -> Self {
        Self {
            price_in_fri: value.price_in_fri.to_bytes_be().to_vec(),
            price_in_wei: value.price_in_wei.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireRevertedInvocation {
    pub revert_reason: String,
}
impl From<rpc::RevertedInvocation> for WireRevertedInvocation {
    fn from(value: rpc::RevertedInvocation) -> Self {
        Self {
            revert_reason: value.revert_reason,
        }
    }
}

pub struct WireSierraEntryPoint {
    pub selector: Vec<u8>,
    pub function_idx: u64,
}
impl From<rpc::SierraEntryPoint> for WireSierraEntryPoint {
    fn from(value: rpc::SierraEntryPoint) -> Self {
        Self {
            selector: value.selector.to_bytes_be().to_vec(),
            function_idx: value.function_idx,
        }
    }
}

pub struct WireStateDiff {
    pub storage_diffs: Vec<WireContractStorageDiffItem>,
    pub deprecated_declared_classes: Vec<Vec<u8>>,
    pub declared_classes: Vec<WireDeclaredClassItem>,
    pub migrated_compiled_classes: Option<Vec<WireMigratedCompiledClassItem>>,
    pub deployed_contracts: Vec<WireDeployedContractItem>,
    pub replaced_classes: Vec<WireReplacedClassItem>,
    pub nonces: Vec<WireNonceUpdate>,
}
impl From<rpc::StateDiff> for WireStateDiff {
    fn from(value: rpc::StateDiff) -> Self {
        Self {
            storage_diffs: value
                .storage_diffs
                .into_iter()
                .map(|item| item.into())
                .collect(),
            deprecated_declared_classes: value
                .deprecated_declared_classes
                .into_iter()
                .map(|item| item.to_bytes_be().to_vec())
                .collect(),
            declared_classes: value
                .declared_classes
                .into_iter()
                .map(|item| item.into())
                .collect(),
            migrated_compiled_classes: value
                .migrated_compiled_classes
                .map(|item| item.into_iter().map(|item| item.into()).collect()),
            deployed_contracts: value
                .deployed_contracts
                .into_iter()
                .map(|item| item.into())
                .collect(),
            replaced_classes: value
                .replaced_classes
                .into_iter()
                .map(|item| item.into())
                .collect(),
            nonces: value.nonces.into_iter().map(|item| item.into()).collect(),
        }
    }
}

pub struct WireStateUpdate {
    pub block_hash: Vec<u8>,
    pub old_root: Vec<u8>,
    pub new_root: Vec<u8>,
    pub state_diff: WireStateDiff,
}
impl From<rpc::StateUpdate> for WireStateUpdate {
    fn from(value: rpc::StateUpdate) -> Self {
        Self {
            block_hash: value.block_hash.to_bytes_be().to_vec(),
            old_root: value.old_root.to_bytes_be().to_vec(),
            new_root: value.new_root.to_bytes_be().to_vec(),
            state_diff: value.state_diff.into(),
        }
    }
}

pub struct WireStorageEntry {
    pub key: Vec<u8>,
    pub value: Vec<u8>,
}
impl From<rpc::StorageEntry> for WireStorageEntry {
    fn from(value: rpc::StorageEntry) -> Self {
        Self {
            key: value.key.to_bytes_be().to_vec(),
            value: value.value.to_bytes_be().to_vec(),
        }
    }
}

pub struct WireStorageProof {
    pub classes_proof: Vec<WireMerkleProofNode>,
    pub contracts_proof: WireContractsProof,
    pub contracts_storage_proofs: Vec<Vec<WireMerkleProofNode>>,
    pub global_roots: WireGlobalRoots,
}
impl From<rpc::StorageProof> for WireStorageProof {
    fn from(value: rpc::StorageProof) -> Self {
        Self {
            classes_proof: value
                .classes_proof
                .into_iter()
                .map(|(hash, node)| WireMerkleProofNode {
                    hash: hash.to_bytes_be().to_vec(),
                    node: node.into(),
                })
                .collect(),
            contracts_proof: value.contracts_proof.into(),
            contracts_storage_proofs: value
                .contracts_storage_proofs
                .into_iter()
                .map(|item| {
                    item.into_iter()
                        .map(|(hash, node)| WireMerkleProofNode {
                            hash: hash.to_bytes_be().to_vec(),
                            node: node.into(),
                        })
                        .collect()
                })
                .collect(),
            global_roots: value.global_roots.into(),
        }
    }
}

pub struct WireStorageResult {
    pub value: Vec<u8>,
    pub last_update_block: u64,
}
impl From<rpc::StorageResult> for WireStorageResult {
    fn from(value: rpc::StorageResult) -> Self {
        Self {
            value: value.value.to_bytes_be().to_vec(),
            last_update_block: value.last_update_block,
        }
    }
}

pub struct WireSyncStatus {
    pub starting_block_hash: Vec<u8>,
    pub starting_block_num: u64,
    pub current_block_hash: Vec<u8>,
    pub current_block_num: u64,
    pub highest_block_hash: Vec<u8>,
    pub highest_block_num: u64,
}
impl From<rpc::SyncStatus> for WireSyncStatus {
    fn from(value: rpc::SyncStatus) -> Self {
        Self {
            starting_block_hash: value.starting_block_hash.to_bytes_be().to_vec(),
            starting_block_num: value.starting_block_num,
            current_block_hash: value.current_block_hash.to_bytes_be().to_vec(),
            current_block_num: value.current_block_num,
            highest_block_hash: value.highest_block_hash.to_bytes_be().to_vec(),
            highest_block_num: value.highest_block_num,
        }
    }
}

#[derive(Default)]
pub enum WireSyncStatusTypeKind {
    #[default]
    Syncing,
    NotSyncing,
}
#[derive(Default)]
pub struct WireSyncStatusType {
    pub kind: WireSyncStatusTypeKind,
    pub syncing: Option<WireSyncStatus>,
}
impl From<rpc::SyncStatusType> for WireSyncStatusType {
    fn from(value: rpc::SyncStatusType) -> Self {
        match value {
            rpc::SyncStatusType::Syncing(value) => Self {
                kind: WireSyncStatusTypeKind::Syncing,
                syncing: Some(value.into()),
            },
            rpc::SyncStatusType::NotSyncing => Self {
                kind: WireSyncStatusTypeKind::NotSyncing,
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireTraceBlockTransactionsResultKind {
    #[default]
    Traces,
    TracesWithInitialReads,
}
#[derive(Default)]
pub struct WireTraceBlockTransactionsResult {
    pub kind: WireTraceBlockTransactionsResultKind,
    pub traces: Option<Vec<WireTransactionTraceWithHash>>,
    pub traces_with_initial_reads: Option<WireTraceBlockTransactionsResultTracesWithInitialReads>,
}
pub struct WireTraceBlockTransactionsResultTracesWithInitialReads {
    pub traces: Vec<WireTransactionTraceWithHash>,
    pub initial_reads: WireInitialReads,
}
impl From<rpc::TraceBlockTransactionsResult> for WireTraceBlockTransactionsResult {
    fn from(value: rpc::TraceBlockTransactionsResult) -> Self {
        match value {
            rpc::TraceBlockTransactionsResult::Traces(value) => Self {
                kind: WireTraceBlockTransactionsResultKind::Traces,
                traces: Some(value.into_iter().map(|item| item.into()).collect()),
                ..Self::default()
            },
            rpc::TraceBlockTransactionsResult::TracesWithInitialReads {
                traces,
                initial_reads,
            } => Self {
                kind: WireTraceBlockTransactionsResultKind::TracesWithInitialReads,
                traces_with_initial_reads: Some(
                    WireTraceBlockTransactionsResultTracesWithInitialReads {
                        traces: traces.into_iter().map(|item| item.into()).collect(),
                        initial_reads: initial_reads.into(),
                    },
                ),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireTransactionKind {
    #[default]
    Invoke,
    L1Handler,
    Declare,
    Deploy,
    DeployAccount,
}
#[derive(Default)]
pub struct WireTransaction {
    pub kind: WireTransactionKind,
    pub invoke: Option<WireInvokeTransaction>,
    pub l1_handler: Option<WireL1HandlerTransaction>,
    pub declare: Option<WireDeclareTransaction>,
    pub deploy: Option<WireDeployTransaction>,
    pub deploy_account: Option<WireDeployAccountTransaction>,
}
impl From<rpc::Transaction> for WireTransaction {
    fn from(value: rpc::Transaction) -> Self {
        match value {
            rpc::Transaction::Invoke(value) => Self {
                kind: WireTransactionKind::Invoke,
                invoke: Some(value.into()),
                ..Self::default()
            },
            rpc::Transaction::L1Handler(value) => Self {
                kind: WireTransactionKind::L1Handler,
                l1_handler: Some(value.into()),
                ..Self::default()
            },
            rpc::Transaction::Declare(value) => Self {
                kind: WireTransactionKind::Declare,
                declare: Some(value.into()),
                ..Self::default()
            },
            rpc::Transaction::Deploy(value) => Self {
                kind: WireTransactionKind::Deploy,
                deploy: Some(value.into()),
                ..Self::default()
            },
            rpc::Transaction::DeployAccount(value) => Self {
                kind: WireTransactionKind::DeployAccount,
                deploy_account: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireTransactionContentKind {
    #[default]
    Invoke,
    L1Handler,
    Declare,
    Deploy,
    DeployAccount,
}
#[derive(Default)]
pub struct WireTransactionContent {
    pub kind: WireTransactionContentKind,
    pub invoke: Option<WireInvokeTransactionContent>,
    pub l1_handler: Option<WireL1HandlerTransactionContent>,
    pub declare: Option<WireDeclareTransactionContent>,
    pub deploy: Option<WireDeployTransactionContent>,
    pub deploy_account: Option<WireDeployAccountTransactionContent>,
}
impl From<rpc::TransactionContent> for WireTransactionContent {
    fn from(value: rpc::TransactionContent) -> Self {
        match value {
            rpc::TransactionContent::Invoke(value) => Self {
                kind: WireTransactionContentKind::Invoke,
                invoke: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionContent::L1Handler(value) => Self {
                kind: WireTransactionContentKind::L1Handler,
                l1_handler: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionContent::Declare(value) => Self {
                kind: WireTransactionContentKind::Declare,
                declare: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionContent::Deploy(value) => Self {
                kind: WireTransactionContentKind::Deploy,
                deploy: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionContent::DeployAccount(value) => Self {
                kind: WireTransactionContentKind::DeployAccount,
                deploy_account: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub enum WireTransactionFinalityStatus {
    PreConfirmed,
    AcceptedOnL2,
    AcceptedOnL1,
}
impl From<rpc::TransactionFinalityStatus> for WireTransactionFinalityStatus {
    fn from(value: rpc::TransactionFinalityStatus) -> Self {
        match value {
            rpc::TransactionFinalityStatus::PreConfirmed => Self::PreConfirmed,
            rpc::TransactionFinalityStatus::AcceptedOnL2 => Self::AcceptedOnL2,
            rpc::TransactionFinalityStatus::AcceptedOnL1 => Self::AcceptedOnL1,
        }
    }
}

#[derive(Default)]
pub enum WireTransactionReceiptKind {
    #[default]
    Invoke,
    L1Handler,
    Declare,
    Deploy,
    DeployAccount,
}
#[derive(Default)]
pub struct WireTransactionReceipt {
    pub kind: WireTransactionReceiptKind,
    pub invoke: Option<WireInvokeTransactionReceipt>,
    pub l1_handler: Option<WireL1HandlerTransactionReceipt>,
    pub declare: Option<WireDeclareTransactionReceipt>,
    pub deploy: Option<WireDeployTransactionReceipt>,
    pub deploy_account: Option<WireDeployAccountTransactionReceipt>,
}
impl From<rpc::TransactionReceipt> for WireTransactionReceipt {
    fn from(value: rpc::TransactionReceipt) -> Self {
        match value {
            rpc::TransactionReceipt::Invoke(value) => Self {
                kind: WireTransactionReceiptKind::Invoke,
                invoke: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionReceipt::L1Handler(value) => Self {
                kind: WireTransactionReceiptKind::L1Handler,
                l1_handler: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionReceipt::Declare(value) => Self {
                kind: WireTransactionReceiptKind::Declare,
                declare: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionReceipt::Deploy(value) => Self {
                kind: WireTransactionReceiptKind::Deploy,
                deploy: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionReceipt::DeployAccount(value) => Self {
                kind: WireTransactionReceiptKind::DeployAccount,
                deploy_account: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireTransactionReceiptWithBlockInfo {
    pub receipt: WireTransactionReceipt,
    pub block: WireReceiptBlock,
}
impl From<rpc::TransactionReceiptWithBlockInfo> for WireTransactionReceiptWithBlockInfo {
    fn from(value: rpc::TransactionReceiptWithBlockInfo) -> Self {
        Self {
            receipt: value.receipt.into(),
            block: value.block.into(),
        }
    }
}

#[derive(Default)]
pub enum WireTransactionStatusKind {
    #[default]
    Received,
    Candidate,
    PreConfirmed,
    AcceptedOnL2,
    AcceptedOnL1,
}
#[derive(Default)]
pub struct WireTransactionStatus {
    pub kind: WireTransactionStatusKind,
    pub pre_confirmed: Option<WireExecutionResult>,
    pub accepted_on_l2: Option<WireExecutionResult>,
    pub accepted_on_l1: Option<WireExecutionResult>,
}
impl From<rpc::TransactionStatus> for WireTransactionStatus {
    fn from(value: rpc::TransactionStatus) -> Self {
        match value {
            rpc::TransactionStatus::Received => Self {
                kind: WireTransactionStatusKind::Received,
                ..Self::default()
            },
            rpc::TransactionStatus::Candidate => Self {
                kind: WireTransactionStatusKind::Candidate,
                ..Self::default()
            },
            rpc::TransactionStatus::PreConfirmed(value) => Self {
                kind: WireTransactionStatusKind::PreConfirmed,
                pre_confirmed: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionStatus::AcceptedOnL2(value) => Self {
                kind: WireTransactionStatusKind::AcceptedOnL2,
                accepted_on_l2: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionStatus::AcceptedOnL1(value) => Self {
                kind: WireTransactionStatusKind::AcceptedOnL1,
                accepted_on_l1: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

#[derive(Default)]
pub enum WireTransactionTraceKind {
    #[default]
    Invoke,
    DeployAccount,
    L1Handler,
    Declare,
}
#[derive(Default)]
pub struct WireTransactionTrace {
    pub kind: WireTransactionTraceKind,
    pub invoke: Option<WireInvokeTransactionTrace>,
    pub deploy_account: Option<WireDeployAccountTransactionTrace>,
    pub l1_handler: Option<WireL1HandlerTransactionTrace>,
    pub declare: Option<WireDeclareTransactionTrace>,
}
impl From<rpc::TransactionTrace> for WireTransactionTrace {
    fn from(value: rpc::TransactionTrace) -> Self {
        match value {
            rpc::TransactionTrace::Invoke(value) => Self {
                kind: WireTransactionTraceKind::Invoke,
                invoke: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionTrace::DeployAccount(value) => Self {
                kind: WireTransactionTraceKind::DeployAccount,
                deploy_account: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionTrace::L1Handler(value) => Self {
                kind: WireTransactionTraceKind::L1Handler,
                l1_handler: Some(value.into()),
                ..Self::default()
            },
            rpc::TransactionTrace::Declare(value) => Self {
                kind: WireTransactionTraceKind::Declare,
                declare: Some(value.into()),
                ..Self::default()
            },
        }
    }
}

pub struct WireTransactionTraceWithHash {
    pub transaction_hash: Vec<u8>,
    pub trace_root: WireTransactionTrace,
}
impl From<rpc::TransactionTraceWithHash> for WireTransactionTraceWithHash {
    fn from(value: rpc::TransactionTraceWithHash) -> Self {
        Self {
            transaction_hash: value.transaction_hash.to_bytes_be().to_vec(),
            trace_root: value.trace_root.into(),
        }
    }
}

pub struct WireTransactionWithReceipt {
    pub transaction: WireTransactionContent,
    pub receipt: WireTransactionReceipt,
}
impl From<rpc::TransactionWithReceipt> for WireTransactionWithReceipt {
    fn from(value: rpc::TransactionWithReceipt) -> Self {
        Self {
            transaction: value.transaction.into(),
            receipt: value.receipt.into(),
        }
    }
}

pub struct WireMerkleProofNode {
    pub hash: Vec<u8>,
    pub node: WireMerkleNode,
}
