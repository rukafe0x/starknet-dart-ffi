# Nonce coordination and recovery

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Serialize coordinated submissions by chain and sender within one engine. Keep confirmed progress and an unresolved digest in memory. Reconcile an ambiguous response by hash once. Require explicit resolution if that fails. A missing transaction can reflect propagation delay, so never infer rejection from a missing hash or retry the write. Separate processes need external coordination. Detached preparation does not reserve a nonce.

For a rotation, keep the pending hash and both public keys in the same native lane after write acknowledgement. This allows nonce progression while blocking conflicting coordinated writes until confirmation. Verify the key at the receipt block and latest state. A successful change invalidates sibling signer associations on that engine. Revalidate or reconnect them. Tracking by hash and caller-managed detached submissions remain separate. [Account workflow](../how-to-contribute.mdx#test-accounts)
