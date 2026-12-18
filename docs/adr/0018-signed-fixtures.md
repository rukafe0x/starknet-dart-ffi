# Signed provider fixtures

Accepted 18 December 2026.

Load independent signed inputs on isolated restores for read, write and contract tests. Validate the dump checksum, chain and sender nonces before use. Preserve signatures over intentionally invalid fields so error-code assertions exercise the intended rejection.
