# SDK-driven fixture deployment

Accepted 18 December 2026.

Use eight ordered SDK transactions to seed Devnet. The tooling encodes the local Cairo 1 account call to the UDC, checks each receipt and deployed class, then restores the candidate before publication. The shared snapshot continues to provide reproducible test inputs.
