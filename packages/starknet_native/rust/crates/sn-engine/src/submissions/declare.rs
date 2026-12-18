use super::{V3Fields, WriteMethod, check_size, felt, felts};
use crate::{ReadProvider, Result, protocol as rpc};
use serde::{Serialize, Serializer};
use std::fmt::LowerHex;

pub struct DeclareV3 {
    pub common: V3Fields,
    pub sender_address: Vec<u8>,
    pub compiled_class_hash: Vec<u8>,
    pub account_deployment_data: Vec<u8>,
    pub contract_class: SierraClass,
}

pub struct SierraClass {
    pub sierra_program: Vec<u8>,
    pub contract_class_version: String,
    pub constructor: Vec<(Vec<u8>, u64)>,
    pub external: Vec<(Vec<u8>, u64)>,
    pub l1_handler: Vec<(Vec<u8>, u64)>,
    pub abi: Option<String>,
}

impl ReadProvider {
    pub async fn add_declare_transaction(
        &self,
        tx: DeclareV3,
    ) -> Result<rpc::DeclareTransactionResult> {
        self.submit(WriteMethod::Declare, move || tx.prepare())
            .await
    }
}

impl DeclareV3 {
    pub(super) fn prepare(self) -> Result<DeclareParams> {
        let op = WriteMethod::Declare.operation();
        let common = self.common;
        let class = self.contract_class;
        let entry_sizes = [&class.constructor, &class.external, &class.l1_handler]
            .into_iter()
            .flat_map(|entries| {
                entries
                    .iter()
                    .map(|(selector, _)| selector.len().saturating_add(8))
            });
        check_size(
            op,
            [
                common.signature.len(),
                common.nonce.len(),
                common.paymaster_data.len(),
                self.sender_address.len(),
                self.compiled_class_hash.len(),
                self.account_deployment_data.len(),
                class.sierra_program.len(),
                class.contract_class_version.len(),
                class.abi.as_ref().map_or(0, String::len),
            ]
            .into_iter()
            .chain(entry_sizes),
        )?;
        let entry_points = |input: Vec<(Vec<u8>, u64)>| -> Result<Vec<rpc::SierraEntryPoint>> {
            input
                .into_iter()
                .map(|(selector, function_idx)| {
                    Ok(rpc::SierraEntryPoint {
                        selector: felt(&selector, op)?,
                        function_idx,
                    })
                })
                .collect()
        };
        let omit_abi = class.abi.is_none();
        Ok(DeclareParams {
            transaction: rpc::BroadcastedDeclareTransactionV3 {
                sender_address: felt(&self.sender_address, op)?,
                compiled_class_hash: felt(&self.compiled_class_hash, op)?,
                signature: felts(&common.signature, op)?,
                nonce: felt(&common.nonce, op)?,
                contract_class: rpc::FlattenedSierraClass {
                    sierra_program: felts(&class.sierra_program, op)?,
                    contract_class_version: class.contract_class_version,
                    entry_points_by_type: rpc::EntryPointsByType {
                        constructor: entry_points(class.constructor)?,
                        external: entry_points(class.external)?,
                        l1_handler: entry_points(class.l1_handler)?,
                    },
                    // Only the adapter uses this placeholder. It omits the member.
                    abi: class.abi.unwrap_or_default(),
                }
                .into(),
                resource_bounds: common.resource_bounds,
                tip: common.tip,
                paymaster_data: felts(&common.paymaster_data, op)?,
                account_deployment_data: felts(&self.account_deployment_data, op)?,
                nonce_data_availability_mode: common.nonce_data_availability_mode,
                fee_data_availability_mode: common.fee_data_availability_mode,
                is_query: false,
            },
            omit_abi,
        })
    }
}

pub(super) struct DeclareParams {
    pub(super) transaction: rpc::BroadcastedDeclareTransactionV3,
    pub(super) omit_abi: bool,
}

struct Hex<'a, T>(&'a T);

impl<T: LowerHex> Serialize for Hex<'_, T> {
    fn serialize<S: Serializer>(&self, serializer: S) -> std::result::Result<S::Ok, S::Error> {
        serializer.collect_str(&format_args!("{:#x}", self.0))
    }
}

struct FeltArray<'a>(&'a [rpc::Felt]);

impl Serialize for FeltArray<'_> {
    fn serialize<S: Serializer>(&self, serializer: S) -> std::result::Result<S::Ok, S::Error> {
        serializer.collect_seq(self.0.iter().map(Hex))
    }
}

impl Serialize for DeclareParams {
    fn serialize<S: Serializer>(&self, serializer: S) -> std::result::Result<S::Ok, S::Error> {
        #[derive(Serialize)]
        struct Params<'a> {
            declare_transaction: DeclareBody<'a>,
        }
        Params {
            declare_transaction: DeclareBody(self),
        }
        .serialize(serializer)
    }
}

pub(super) struct DeclareBody<'a>(pub(super) &'a DeclareParams);
impl Serialize for DeclareBody<'_> {
    fn serialize<S: Serializer>(&self, serializer: S) -> std::result::Result<S::Ok, S::Error> {
        let tx = &self.0.transaction;
        if !self.0.omit_abi {
            return tx.serialize(serializer);
        }
        #[derive(Serialize)]
        struct Class<'a> {
            sierra_program: FeltArray<'a>,
            contract_class_version: &'a str,
            entry_points_by_type: &'a rpc::EntryPointsByType,
        }
        #[derive(Serialize)]
        struct Transaction<'a> {
            r#type: &'static str,
            version: &'static str,
            sender_address: Hex<'a, rpc::Felt>,
            compiled_class_hash: Hex<'a, rpc::Felt>,
            signature: FeltArray<'a>,
            nonce: Hex<'a, rpc::Felt>,
            contract_class: Class<'a>,
            resource_bounds: &'a rpc::ResourceBoundsMapping,
            tip: Hex<'a, u64>,
            paymaster_data: FeltArray<'a>,
            account_deployment_data: FeltArray<'a>,
            nonce_data_availability_mode: &'a rpc::DataAvailabilityMode,
            fee_data_availability_mode: &'a rpc::DataAvailabilityMode,
        }
        Transaction {
            r#type: "DECLARE",
            version: if tx.is_query {
                "0x100000000000000000000000000000003"
            } else {
                "0x3"
            },
            sender_address: Hex(&tx.sender_address),
            compiled_class_hash: Hex(&tx.compiled_class_hash),
            signature: FeltArray(&tx.signature),
            nonce: Hex(&tx.nonce),
            contract_class: Class {
                sierra_program: FeltArray(&tx.contract_class.sierra_program),
                contract_class_version: &tx.contract_class.contract_class_version,
                entry_points_by_type: &tx.contract_class.entry_points_by_type,
            },
            resource_bounds: &tx.resource_bounds,
            tip: Hex(&tx.tip),
            paymaster_data: FeltArray(&tx.paymaster_data),
            account_deployment_data: FeltArray(&tx.account_deployment_data),
            nonce_data_availability_mode: &tx.nonce_data_availability_mode,
            fee_data_availability_mode: &tx.fee_data_availability_mode,
        }
        .serialize(serializer)
    }
}
