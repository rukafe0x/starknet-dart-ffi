# ADR 0010. HTTP write submission

**Status** Approved for Phase 2B and 3B implementation on 7 December 2026.

## Context

RPC 0.10.2 defines three v3 submission methods. The current transport retries eligible reads. A write may have been processed by the node before a connection or response failed. The pinned upstream crate has typed methods and serializers for all three. Its flattened Sierra type requires an ABI string that the specification permits callers to omit. Changes to generated bindings also affect the native consumer artifacts. [Compatibility audit](../write-rpc-compatibility.md)

## Proposed decision

Extend the existing HTTP provider with typed prepared transactions and one application-level send for each submission attempt. Share the runtime, transport, client and pool. Preserve read retry behavior and publish a conservative write outcome through additive exception fields. Qualify pooled connection recovery with a socket fixture before the first write path is accepted. Require zero repeat transmission after a request may have started sending.

Keep encoding in Rust, with upstream types and serializers for supported shapes. Use a typed declare serializer only when the ABI is absent. Preserve presence and text as prepared by the caller, and validate parity with the upstream path. Document the upstream `u64` entry-point index ceiling. Keep a single package and binding surface. Pair application bindings and native binaries and verify them in the existing no-Rust consumer path. [Detailed provider design](../http-write-provider-design.md)

## Alternatives considered

- Applying the read retry policy to writes would make a timeout or gateway failure trigger a second potentially dispatched operation. Using a second client or disabling pooling would depart from the provider's common lifecycle and connection reuse. The approved write egress guarantee governs use of the existing pooled transport.
- Defaulting an omitted ABI to an empty string would change the externally prepared form and assume equivalence the schema does not establish. A pinned upstream change is a longer-term option if it adds explicit compatible omission behavior. A library fork or a generic JSON-RPC method would expand the maintenance and API scope.
- Separate read and write binaries or a new build feature would add artifact, ABI and CI combinations. Measure the incremental size before revisiting.
- Using generic Dart maps or serialized transaction JSON would transfer protocol decisions outside the Rust engine. Typed fields and a bounded diagnostic representation are sufficient for the three methods.

## Qualification

The approved policy permits pooled recovery of a provably unsent request. Tests count connections and request bytes after submission may have started. The omitted-ABI adapter is exercised through actual FRB with absence, an empty string and supplied text. Signed Devnet and target-specific artifact evidence are recorded separately. [Validation record](../../validation/phase-2b-3b.md) · [Implementation and acceptance plan](../phase-2b-3b-plan.md)
