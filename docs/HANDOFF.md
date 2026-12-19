# Latest handoff

2026-12-19 14:57 America/Santiago · Codex · main at `7874bfe`.

Added the MkDocs portal, an allowlist for the canonical repository guides, fresh landing pages, and a GitHub Pages workflow that builds the guides and Dart API together. The changes are local. The existing license and README security warning edits remain in the working tree.

WSL passed the strict MkDocs build. Dartdoc generated seven public libraries with zero warnings or errors. A temporary HTTP server returned 200 for the main guides, API reference and search index. The generated site excludes the handoff, tasks and current state. The workflow YAML parsed and `git diff --check` passed. Hosted deployment remains unverified.

After pushing to `main`, choose **GitHub Actions** under **Settings → Pages → Source** and manually start **Documentation Pages** from **Actions**. Verify the environment URL and the generated reference. [Preview and deployment steps](publish-documentation.md)

Phase 6 passed local functional acceptance. Hosted, platform and network qualification and production signer review remain open. [Validation](../validation/README.md#phase-6-contracts) · [Tasks](TASKS.md)
