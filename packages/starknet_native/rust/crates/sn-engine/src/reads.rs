use crate::{Error, Kind, ReadProvider, Result, protocol::*};
use starknet_rust_providers::{
    Provider,
    jsonrpc::{JsonRpcMethod, JsonRpcResponse, JsonRpcTransport},
};

impl ReadProvider {
    pub async fn block_hash_and_number(&self) -> Result<BlockHashAndNumber> {
        self.read("blockHashAndNumber", self.client.block_hash_and_number())
            .await
    }

    pub async fn syncing(&self) -> Result<SyncStatusType> {
        self.read("syncing", self.client.syncing()).await
    }

    pub async fn get_block_with_tx_hashes(
        &self,
        block_id: BlockId,
    ) -> Result<MaybePreConfirmedBlockWithTxHashes> {
        self.read(
            "getBlockWithTxHashes",
            self.client.get_block_with_tx_hashes(block_id),
        )
        .await
    }

    pub async fn get_block_with_txs(
        &self,
        block_id: BlockId,
        flags: Option<&[TransactionResponseFlag]>,
    ) -> Result<MaybePreConfirmedBlockWithTxs> {
        self.read(
            "getBlockWithTxs",
            self.client.get_block_with_txs(block_id, flags),
        )
        .await
    }

    pub async fn get_block_with_receipts(
        &self,
        block_id: BlockId,
        flags: Option<&[TransactionResponseFlag]>,
    ) -> Result<MaybePreConfirmedBlockWithReceipts> {
        self.read(
            "getBlockWithReceipts",
            self.client.get_block_with_receipts(block_id, flags),
        )
        .await
    }

    pub async fn get_block_transaction_count(&self, block_id: BlockId) -> Result<u64> {
        self.read(
            "getBlockTransactionCount",
            self.client.get_block_transaction_count(block_id),
        )
        .await
    }

    pub async fn get_transaction_by_hash(
        &self,
        hash: Felt,
        flags: Option<&[TransactionResponseFlag]>,
    ) -> Result<Transaction> {
        self.read(
            "getTransactionByHash",
            self.client.get_transaction_by_hash(hash, flags),
        )
        .await
    }

    pub async fn get_transaction_by_block_id_and_index(
        &self,
        block_id: BlockId,
        index: u64,
        flags: Option<&[TransactionResponseFlag]>,
    ) -> Result<Transaction> {
        self.read(
            "getTransactionByBlockIdAndIndex",
            self.client
                .get_transaction_by_block_id_and_index(block_id, index, flags),
        )
        .await
    }

    pub async fn get_transaction_receipt(
        &self,
        hash: Felt,
    ) -> Result<TransactionReceiptWithBlockInfo> {
        self.read(
            "getTransactionReceipt",
            self.client.get_transaction_receipt(hash),
        )
        .await
    }

    pub async fn get_transaction_status(&self, hash: Felt) -> Result<TransactionStatus> {
        self.read(
            "getTransactionStatus",
            self.client.get_transaction_status(hash),
        )
        .await
    }

    pub async fn get_messages_status(&self, hash: Hash256) -> Result<Vec<MessageStatus>> {
        self.read("getMessagesStatus", self.client.get_messages_status(hash))
            .await
    }

    pub async fn get_storage_at(
        &self,
        address: Felt,
        key: Felt,
        block_id: BlockId,
        flags: Option<&[StorageResponseFlag]>,
    ) -> Result<GetStorageAtResult> {
        self.read(
            "getStorageAt",
            self.client.get_storage_at(address, key, block_id, flags),
        )
        .await
    }

    pub async fn get_class(&self, block_id: BlockId, hash: Felt) -> Result<ContractClass> {
        self.read("getClass", self.client.get_class(block_id, hash))
            .await
    }

    pub async fn get_class_hash_at(&self, block_id: BlockId, address: Felt) -> Result<Felt> {
        self.read(
            "getClassHashAt",
            self.client.get_class_hash_at(block_id, address),
        )
        .await
    }

    pub async fn get_class_at(&self, block_id: BlockId, address: Felt) -> Result<ContractClass> {
        self.read("getClassAt", self.client.get_class_at(block_id, address))
            .await
    }

    pub async fn get_nonce(&self, block_id: BlockId, address: Felt) -> Result<Felt> {
        self.read("getNonce", self.client.get_nonce(block_id, address))
            .await
    }

    pub async fn call(&self, request: FunctionCall, block_id: BlockId) -> Result<Vec<Felt>> {
        self.read("call", self.client.call(request, block_id)).await
    }

    pub async fn get_events(
        &self,
        filter: EventFilter,
        continuation_token: Option<String>,
        chunk_size: u64,
    ) -> Result<EventsPage> {
        self.read(
            "getEvents",
            self.client
                .get_events(filter, continuation_token, chunk_size),
        )
        .await
    }

    pub async fn get_storage_proof(
        &self,
        block_id: ConfirmedBlockId,
        class_hashes: &[Felt],
        addresses: &[Felt],
        storage_keys: &[ContractStorageKeys],
    ) -> Result<StorageProof> {
        self.read(
            "getStorageProof",
            self.client
                .get_storage_proof(block_id, class_hashes, addresses, storage_keys),
        )
        .await
    }

    pub async fn trace_transaction(&self, hash: Felt) -> Result<TransactionTrace> {
        self.read("traceTransaction", self.client.trace_transaction(hash))
            .await
    }

    pub async fn trace_block_transactions(
        &self,
        block_id: ConfirmedBlockId,
        flags: Option<&[TraceFlag]>,
    ) -> Result<TraceBlockTransactionsResult> {
        self.read(
            "traceBlockTransactions",
            self.client.trace_block_transactions(block_id, flags),
        )
        .await
    }

    pub async fn get_state_update(
        &self,
        block_id: BlockId,
        addresses: Option<Vec<Felt>>,
    ) -> Result<MaybePreConfirmedStateUpdate> {
        let Some(addresses) = addresses else {
            return self
                .read("getStateUpdate", self.client.get_state_update(block_id))
                .await;
        };
        let request = requests::GetStateUpdateRequest {
            block_id,
            contract_addresses: Some(addresses),
        };
        self.guarded("getStateUpdate", async {
            let result = self
                .transport
                .send_request(JsonRpcMethod::GetStateUpdate, request)
                .await
                .map_err(|source| Error {
                    operation: "getStateUpdate",
                    ..source
                })?;
            match result {
                JsonRpcResponse::Success { result, .. } => Ok(result),
                JsonRpcResponse::Error { .. } => Err(Error::new(Kind::Protocol, "getStateUpdate")),
            }
        })
        .await
    }
}
