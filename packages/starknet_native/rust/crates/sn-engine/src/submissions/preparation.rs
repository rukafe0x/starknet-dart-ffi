//! Shared v3 preparation. Query versions can only enter the read transport.
use super::{
    declare::{DeclareBody, DeclareParams},
    *,
};
use rpc::{DataAvailabilityMode as Da, Felt, ResourceBounds};
use starknet_rust_core::utils::get_contract_address;
use starknet_rust_crypto::poseidon_hash_many;
use starknet_rust_providers::{
    Provider,
    jsonrpc::{JsonRpcResponse, JsonRpcTransport},
};

pub enum Input {
    Invoke(InvokeV3),
    Declare(DeclareV3),
    Deploy(DeployAccountV3),
}
enum Body {
    Invoke(rpc::BroadcastedInvokeTransaction),
    Declare(DeclareParams),
    Deploy(rpc::BroadcastedDeployAccountTransactionV3),
}
pub struct Prepared(Body);
impl Serialize for Prepared {
    fn serialize<S: serde::Serializer>(&self, s: S) -> std::result::Result<S::Ok, S::Error> {
        match &self.0 {
            Body::Invoke(t) => t.serialize(s),
            Body::Declare(t) => DeclareBody(t).serialize(s),
            Body::Deploy(t) => t.serialize(s),
        }
    }
}
impl Input {
    pub fn prepare(self, query: bool) -> Result<Prepared> {
        Ok(Prepared(match self {
            Self::Invoke(t) => {
                let mut v = t.prepare()?.invoke_transaction;
                v.broadcasted_invoke_txn_v3.is_query = query;
                Body::Invoke(v)
            }
            Self::Declare(t) => {
                let mut v = t.prepare()?;
                v.transaction.is_query = query;
                Body::Declare(v)
            }
            Self::Deploy(t) => {
                let mut v = t.prepare()?.deploy_account_transaction;
                v.is_query = query;
                Body::Deploy(v)
            }
        }))
    }
}
fn hash(fields: &[Felt]) -> Felt {
    poseidon_hash_many(fields)
}
fn resource(name: &[u8], bounds: &ResourceBounds) -> Felt {
    let mut bytes = [0; 32];
    bytes[8 - name.len()..8].copy_from_slice(name);
    bytes[8..16].copy_from_slice(&bounds.max_amount.to_be_bytes());
    bytes[16..].copy_from_slice(&bounds.max_price_per_unit.to_be_bytes());
    Felt::from_bytes_be(&bytes)
}

impl Prepared {
    pub fn hash(&self, chain: Felt) -> Result<Felt> {
        let (prefix, query, address, tip, bounds, paymaster, nonce, nonce_da, fee_da, suffix) =
            match &self.0 {
                Body::Invoke(wrapper) => {
                    let t = &wrapper.broadcasted_invoke_txn_v3;
                    let mut suffix = vec![hash(&t.account_deployment_data), hash(&t.calldata)];
                    if let Some(facts) = &t.proof_facts {
                        suffix.push(hash(facts))
                    }
                    (
                        "invoke",
                        t.is_query,
                        t.sender_address,
                        t.tip,
                        &t.resource_bounds,
                        &t.paymaster_data,
                        t.nonce,
                        t.nonce_data_availability_mode,
                        t.fee_data_availability_mode,
                        suffix,
                    )
                }
                Body::Declare(params) => {
                    if params.omit_abi {
                        return Err(Error::new(
                            Kind::InvalidParameters,
                            "declareHashRequiresAbi",
                        ));
                    }
                    let t = &params.transaction;
                    (
                        "declare",
                        t.is_query,
                        t.sender_address,
                        t.tip,
                        &t.resource_bounds,
                        &t.paymaster_data,
                        t.nonce,
                        t.nonce_data_availability_mode,
                        t.fee_data_availability_mode,
                        vec![
                            hash(&t.account_deployment_data),
                            t.contract_class.class_hash(),
                            t.compiled_class_hash,
                        ],
                    )
                }
                Body::Deploy(t) => {
                    let address = get_contract_address(
                        t.contract_address_salt,
                        t.class_hash,
                        &t.constructor_calldata,
                        Felt::ZERO,
                    );
                    (
                        "deploy_account",
                        t.is_query,
                        address,
                        t.tip,
                        &t.resource_bounds,
                        &t.paymaster_data,
                        t.nonce,
                        t.nonce_data_availability_mode,
                        t.fee_data_availability_mode,
                        vec![
                            hash(&t.constructor_calldata),
                            t.class_hash,
                            t.contract_address_salt,
                        ],
                    )
                }
            };
        let fee = hash(&[
            tip.into(),
            resource(b"L1_GAS", &bounds.l1_gas),
            resource(b"L2_GAS", &bounds.l2_gas),
            resource(b"L1_DATA", &bounds.l1_data_gas),
        ]);
        let modes = ((matches!(nonce_da, Da::L2) as u64) << 32) | matches!(fee_da, Da::L2) as u64;
        let version = if query {
            Felt::from_hex_unchecked("0x100000000000000000000000000000003")
        } else {
            3u64.into()
        };
        let mut fields = vec![
            Felt::from_bytes_be_slice(prefix.as_bytes()),
            version,
            address,
            fee,
            hash(paymaster),
            chain,
            nonce,
            modes.into(),
        ];
        fields.extend(suffix);
        Ok(hash(&fields))
    }
}

impl ReadProvider {
    async fn evaluate<P: Serialize + Send + Sync, T: DeserializeOwned + Send>(
        &self,
        op: &'static str,
        method: JsonRpcMethod,
        params: P,
    ) -> Result<T> {
        self.guarded(op, async {
            match self
                .transport
                .send_request(method, params)
                .await
                .map_err(|e| Error { operation: op, ..e })?
            {
                JsonRpcResponse::Success { result, .. } => Ok(result),
                JsonRpcResponse::Error { .. } => Err(Error::new(Kind::Protocol, op)),
            }
        })
        .await
    }
    pub async fn estimate_fee(
        &self,
        request: Vec<Prepared>,
        block_id: rpc::BlockId,
        simulation_flags: Vec<rpc::SimulationFlagForEstimateFee>,
    ) -> Result<Vec<rpc::FeeEstimate>> {
        #[derive(Serialize)]
        struct Params {
            request: Vec<Prepared>,
            block_id: rpc::BlockId,
            simulation_flags: Vec<rpc::SimulationFlagForEstimateFee>,
        }
        self.evaluate(
            "estimateFee",
            JsonRpcMethod::EstimateFee,
            Params {
                request,
                block_id,
                simulation_flags,
            },
        )
        .await
    }
    pub async fn simulate(
        &self,
        transactions: Vec<Prepared>,
        block_id: rpc::BlockId,
        simulation_flags: Vec<rpc::SimulationFlag>,
    ) -> Result<rpc::SimulateTransactionsResult> {
        #[derive(Serialize)]
        struct Params {
            transactions: Vec<Prepared>,
            block_id: rpc::BlockId,
            simulation_flags: Vec<rpc::SimulationFlag>,
        }
        self.evaluate(
            "simulateTransactions",
            JsonRpcMethod::SimulateTransactions,
            Params {
                transactions,
                block_id,
                simulation_flags,
            },
        )
        .await
    }
    pub async fn estimate_message_fee(
        &self,
        message: rpc::MsgFromL1,
        block: rpc::BlockId,
    ) -> Result<rpc::MessageFeeEstimate> {
        self.read(
            "estimateMessageFee",
            self.client.estimate_message_fee(message, block),
        )
        .await
    }
}
