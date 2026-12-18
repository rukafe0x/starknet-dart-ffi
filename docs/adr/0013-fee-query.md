# Query versions and fee simulation

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Wrap the existing transactions in `EstimatableTransactionV3` only at the estimation boundary. A query signature binds a different version and digest, so query preparations cannot be submitted. Expose separate flag sets for estimation and simulation. Preserve both response shapes and report the RPC transaction index without logging peer data. Reject a shared mutable version flag on broadcast records.

[Implementation and acceptance criteria](../pre-phase-5.md)
