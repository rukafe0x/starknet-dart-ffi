# Independent SDK qualification

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Use the SDK to produce and broadcast real signed transactions on isolated Devnet. Compare hashes and decoded wire objects with separately generated reference fixtures. Keep the externally signed provider regression suite. Passing a provider fixture alone cannot validate local hashing. Separate live network checks, release packaging and security evidence from functional tests.

[Implementation and acceptance criteria](../pre-phase-5.md)

Engine comparisons use checked-in Starknet.js vectors generated from the pinned dump. Every engine case restores an isolated node. The comparison checks starting nonces before signing. See the [fixture maintenance procedure](../how-to-contribute.mdx#maintain-transaction-reference-vectors).
