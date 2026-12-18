# Nonce coordination and recovery

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Serialize coordinated submissions by chain and sender within one engine. Keep confirmed progress and an unresolved digest in memory. Reconcile an ambiguous response by hash once. Require explicit resolution if that fails. A missing transaction can reflect propagation delay, so never infer rejection from a missing hash or retry the write. Separate processes need external coordination. Detached preparation does not reserve a nonce.

[Implementation and acceptance criteria](../pre-phase-5.md)
