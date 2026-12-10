# Write RPC 0.10.2 compatibility

Phase 2B and 3B audit for the three implemented HTTP/HTTPS submission methods. The wire contract comes from the pinned OpenRPC method and core schemas. The Rust column reflects the installed `starknet-rust-core` and `starknet-rust-providers` 0.20.1 source, including the request serializers and the `JsonRpcClient` implementation. [Write schema](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_write_api.json) · [Core schema](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_api_openrpc.json) · [Trace schema](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_trace_api_openrpc.json) · [Pinned upstream source](https://github.com/software-mansion/starknet-rust/tree/60f1959c98ad08f5da54b16d3faea59699408007)

## Methods and results

Each request uses an object with one named parameter. Every method accepts submission version `0x3`. The broadcasted schemas also model the query value `0x100000000000000000000000000000003`. The Rust input types expose `is_query` to choose that encoding. Submission must reject the query value before any HTTP send. Historical versions supported by the read API remain separate.

| RPC method and named parameter | Installed Rust request and result | Public Dart request and result | Coverage and egress checks |
| --- | --- | --- | --- |
| `starknet_addInvokeTransaction` · `invoke_transaction` | `AddInvokeTransactionRequest` wraps `BroadcastedInvokeTransaction` (wrapper around `BroadcastedInvokeTransactionV3`). Returns `InvokeTransactionResult`. | `BroadcastedInvokeTransactionV3` → `InvokeTransactionResult(transactionHash)` | Full typed upstream representation including optional proof fields. Bridge uses packed calldata and nullable proof facts and text. Wire fixtures and signed Devnet invoke passed. Live proof acceptance remains unverified. |
| `starknet_addDeclareTransaction` · `declare_transaction` | `AddDeclareTransactionRequestRef` borrows `BroadcastedDeclareTransaction` (alias of `BroadcastedDeclareTransactionV3`). Returns `DeclareTransactionResult`. | `BroadcastedDeclareTransactionV3` → `DeclareTransactionResult(transactionHash, classHash)` | A typed Rust adapter covers omitted Sierra ABI. The engine supports u64 entry-point indexes. Native bridge fixtures passed optional ABI and large payload cases. Signed Devnet declaration with ABI passed. |
| `starknet_addDeployAccountTransaction` · `deploy_account_transaction` | `AddDeployAccountTransactionRequest` wraps `BroadcastedDeployAccountTransaction` (alias of `BroadcastedDeployAccountTransactionV3`). Returns `DeployAccountTransactionResult`. | `BroadcastedDeployAccountTransactionV3` → `DeployAccountTransactionResult(transactionHash, contractAddress)` | Full typed upstream representation. Bridge uses a fixed class hash and salt and packed constructor calldata. Wire tests preserve constructor order and response address. Signed Devnet deployment passed with controlled prefunding. |

The result members are required and use upstream `Felt`, carried as fixed 32-byte values through FRB. Dart uses `TransactionHash`, `ClassHash`, and `ContractAddress`. A successful response acknowledges submission. The existing read methods establish later status, execution, and finality.

## Fields

R means required and O means optional. A dash indicates that the field belongs to another variant and the proposed constructors and serializers exclude it. This describes allowed SDK inputs rather than imposing a blanket unknown-property rule on the OpenRPC schemas.

| Wire field | Invoke | Declare | Deploy | Pinned Rust form and wire encoding | Proposed bridge and Dart form |
| --- | --- | --- | --- | --- | --- |
| `type` | R | R | R | Upstream emits `INVOKE`, `DECLARE`, or `DEPLOY_ACCOUNT` from the concrete type. | Derived from typed entry point. No user-supplied discriminator. |
| `version` | R | R | R | `is_query` chooses `0x3` or offset `2^128 + 3`. | Public v3 constructors fix the version and expose existing `TransactionVersion`. If the bridge or native API accepts an explicit version, validate exactly 3. |
| `signature` | R | R | R | Ordered `Vec<Felt>` encoded as hex felts. Schema sets no algorithm or element count. | Packed felts, immutable `TransactionSignature`. Preserve every value and its position, including repeats and zero. |
| `nonce` | R | R | R | `Felt` | 32-byte felt, existing `Nonce`. |
| `resource_bounds` | R | R | R | `ResourceBoundsMapping`. All three members `l1_gas`, `l1_data_gas`, and `l2_gas` are required. Each has required `max_amount` and `max_price_per_unit`. | Typed mapping of three records, existing `ResourceBoundsMapping` and `ResourceBounds` with additive validated factories. |
| `resource_bounds.*.max_amount` | R | R | R | `u64`, unsigned hex. | Existing lossless FRB `u64` → Dart `BigInt`. Test `0` and `2^64 - 1`, reject overflow. |
| `resource_bounds.*.max_price_per_unit` | R | R | R | `u128`, unsigned hex. | 16-byte big-endian → Dart `BigInt`. Test `0` and `2^128 - 1`, reject overflow. |
| `tip` | R | R | R | `u64`, unsigned hex. | FRB `u64` → Dart `BigInt`. Validate the unsigned range. |
| `paymaster_data` | R | R | R | `Vec<Felt>` | Packed felts, immutable `List<Felt>`. Preserve supplied empty array. |
| `nonce_data_availability_mode`, `fee_data_availability_mode` | R | R | R | `DataAvailabilityMode`, strings `L1` or `L2`. | Two typed enum fields, existing Dart `DataAvailabilityMode`. |
| `sender_address` | R | R | — | `Felt`, wire `ADDRESS` references `FELT`. | 32-byte felt, existing `ContractAddress`. |
| `account_deployment_data` | R | R | — | `Vec<Felt>` | Packed felts, immutable `List<Felt>`. Preserve supplied empty array. |
| `calldata` | R | — | — | `Vec<Felt>` | Packed felts, existing `Calldata`. |
| `proof_facts` | O | — | — | `Option<Vec<Felt>>` on invoke v3. | Nullable packed felts, nullable immutable `List<Felt>`. Omit absent value, emit explicit empty array. |
| `proof` | O | — | — | `Option<String>` on the invoke broadcast wrapper. Spec defines standard base64 text. | Nullable bounded string. Check pinned syntax and preserve text. Proof generation and validation belong outside the SDK. |
| `compiled_class_hash` | — | R | — | `Felt` | 32-byte felt, existing `ClassHash` used for the provided compiled hash. |
| `contract_class` | — | R | — | `OwnedPtr<FlattenedSierraClass>` | Typed Sierra DTO, proposed `SierraClassForSubmission`. Details below. |
| `class_hash` | — | — | R | `Felt` | 32-byte felt, existing `ClassHash`. The declare response and historical declare models have their own `class_hash` field. |
| `contract_address_salt` | — | — | R | `Felt` | 32-byte felt, existing `Felt`. |
| `constructor_calldata` | — | — | R | `Vec<Felt>` | Packed felts, existing `Calldata`. |

### Sierra class in a declare request

| Wire field | Presence | Pinned Rust form and limitation | Proposed bridge and Dart form |
| --- | --- | --- | --- |
| `sierra_program` | R | `Vec<Felt>` | Packed felts, immutable `List<Felt>`. |
| `contract_class_version` | R | `String`. The core schema description documents current Starknet OS support for `0.1.0`. | Bounded string, preserved as supplied. Enforce the wire type. Leave supported version values to the node. |
| `entry_points_by_type` | R | `EntryPointsByType` requires arrays `CONSTRUCTOR`, `EXTERNAL`, and `L1_HANDLER`. | Reuse typed entry points with validated public factories. Preserve empty arrays and ordering. |
| Each entry point's `selector` | R | `Felt` | 32-byte felt, existing `EntryPointSelector`. |
| Each entry point's `function_idx` | R | JSON integer with minimum zero and no explicit maximum in the schema. `SierraEntryPoint.function_idx` is `u64` in 0.20.1. | Lossless FRB `u64` and Dart `BigInt`. Reject outside `0…2^64 - 1` before sending. Document this ceiling and exercise both boundaries. |
| `abi` | O | `FlattenedSierraClass.abi` is a required `String` in 0.20.1. | Nullable string, with a narrow Rust serializer for absent ABI. Keep absence, supplied empty string, and supplied nonempty string distinct. ABI is text even when it contains JSON. |

For supplied ABI, use the installed upstream serializer. For omitted ABI, use a borrowed typed Serde representation of the declare request, reusing upstream encoders for its nested types and equivalent felt and numeric adapters. Select this branch before serializing the request. Match the upstream encoding for all other fields in parity tests, including the named parameter. This keeps transaction serialization in Rust and avoids a second JSON object containing the Sierra program. The write endpoint, response types, and transport stay shared. An upstream optional ABI serialization type is a candidate contribution. Changing the pinned stack or claiming omitted ABI support requires separate evidence. Cairo 0 compressed classes are legacy read models. [Design](http-write-provider-design.md)

## RPC errors

These codes are listed by the pinned write methods. Codes `52`, `55`, `56`, and `63` have string data in the schema. The other listed errors have no specified data shape. If a peer sends additional structured data, preserve it within the bounded error-details policy.

| Applies to | Code and write-schema name |
| --- | --- |
| All three | `52 INVALID_TRANSACTION_NONCE`, `53 INSUFFICIENT_RESOURCES_FOR_VALIDATE`, `54 INSUFFICIENT_ACCOUNT_BALANCE`, `55 VALIDATION_FAILURE`, `58 NON_ACCOUNT`, `59 DUPLICATE_TX`, `61 UNSUPPORTED_TX_VERSION`, `63 UNEXPECTED_ERROR`, `64 REPLACEMENT_TRANSACTION_UNDERPRICED`, `65 FEE_BELOW_MINIMUM` |
| Invoke | `69 INVALID_PROOF` |
| Declare | `51 CLASS_ALREADY_DECLARED`, `56 COMPILATION_FAILED`, `57 CONTRACT_CLASS_SIZE_IS_TOO_LARGE`, `60 COMPILED_CLASS_HASH_MISMATCH`, `62 UNSUPPORTED_CONTRACT_CLASS_VERSION` |
| Deploy account | `28 CLASS_HASH_NOT_FOUND` from the core error schema |

Handle general JSON-RPC errors at the envelope layer. Parse error `-32700`, invalid request `-32600`, method not found `-32601`, and invalid params `-32602` indicate rejection when returned in a valid correlated node response. Internal error `-32603`, Starknet `63`, unknown codes, and codes outside the definitive set for the current method carry an unknown submission outcome. Error `59` is a rejection of this attempt and provides no acknowledgement of an earlier attempt. [Write errors](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_write_api.json) · [JSON-RPC 2.0 errors](https://www.jsonrpc.org/specification#error_object)

## Devnet evidence

The initial zero-account route probe returned `-32602` on empty parameters for all three write methods. The later fixture verified signed success and selected protocol rejections on a two-account Devnet 0.12.0 with explicit mining. The receipt and transaction checks used the independently expected hashes. Mock evidence covers omitted ABI and invoke proof fields. [Write validation report](../validation/phase-2b-3b.md) · [Devnet release](https://github.com/starknet-io/starknet-devnet/releases/tag/v0.12.0)
