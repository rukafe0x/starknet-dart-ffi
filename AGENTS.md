# Shared project instructions

These repository-wide instructions apply to Codex, Claude Code, and any other coding agent working here. Use the repository files and the current user request to resume work across sessions.

## Start or resume development

1. Read this file, [current state](docs/CURRENT_STATE.md), [tasks](docs/TASKS.md), and [latest handoff](docs/HANDOFF.md). Use the [project map](docs/PROJECT_CONTEXT.md) to find relevant code and documentation.
2. From the repository root, run `git status --short --branch`, `git log -5 --oneline`, `git diff --stat`, and `git diff --cached --stat`. Inspect the relevant diffs and untracked files before editing.
3. Read relevant [decisions](docs/DECISIONS.md) and check the current code and test evidence. Reconcile stale notes and continue the latest verified work that fits the user's request. A backlog entry or checkpoint records work and does not authorize it.

## Development conventions

- Keep Starknet JSON-RPC, transport, and resource ownership in Rust. Keep `sn-engine` independently usable without Dart, Flutter, or FRB. The public Dart package exposes idiomatic types and errors. Its examples use the same public Dart API.
- Keep FRB wire types private to the public API boundary. Edit the handwritten Rust bridge and regenerate checked-in bindings with the pinned generator. Use [the workspace guide](README.md) for commands and [toolchain pins](tool/toolchains.json) for versions. Preserve both production lockfiles and use locked dependency resolution.
- Preserve bounded queues, explicit cancellation, and repeatable shutdown when changing the bridge or transports. Keep plaintext access scoped to explicit local Devnet use. Keep endpoint credentials and raw peer errors out of shared logs and documentation.
- Preserve user changes and work from other agents. Coordinate edits to shared docs and use an isolated worktree for concurrent implementation when appropriate. Commit, push, discard changes, or rewrite history only with user authorization.

## Maintain shared documentation

- When adding public SDK functionality, document its methods, add it to a runnable Dart example and verify it through a functional test. Update the portal index when adding a public category.
- Update [current state](docs/CURRENT_STATE.md) and [tasks](docs/TASKS.md) as work progresses. Keep stable architecture in the existing architecture docs, decisions and meaningful rejected approaches in the ADRs, test evidence in the [validation notes](validation/README.md), and milestones in the [changelog](docs/CHANGELOG.md). Link to the authoritative entry and avoid duplicating details.
- Label observations, assumptions, and unverified items. Record pertinent commands, errors, platform details, and run or commit references. Keep passwords, API tokens, private keys, and other secrets out of the repository.
- Update [the handoff](docs/HANDOFF.md) at meaningful milestones and before ending or pausing a development task. Keep one latest checkpoint with a timestamp and agent, objective, branch and commit, completed and pending work, changed files, checks and results, blockers, assumptions, and exact resume steps. Cite Git and test evidence and identify work still present only in the current checkout.
- Documentation is part of done. For a small task, use a short handoff entry and update other files only where facts changed. Record checks you could not run and why. Workflow guidance and documentation do not replace actual test evidence.
