# Canonical transaction preparation

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Keep one Rust adapter for the three v3 variants. Hash the validated fields with upstream primitives. Keep query, finalized and signed values separate to prevent edits after signing. Accept compiled artifacts and choose the compiled hash algorithm explicitly. Flatten Sierra with upstream ABI formatting because generic JSON re-encoding can change the class hash. Require the ABI for local hashing while preserving omitted ABI on direct submission.

[Implementation and acceptance criteria](../pre-phase-5.md)
