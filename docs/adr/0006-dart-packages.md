# ADR 0006 · Separate Dart public and native packages

**Status** Proposed

Use `starknet` for stable developer-facing models and APIs and `starknet_native` for loader, generated bindings, converters and hook. Both use Dart and avoid Flutter SDK dependencies. The Flutter app owns its lifecycle observer. In-repo development uses native Pub workspace resolution and one lockfile. Validate a consumer outside the workspace using standalone Dart. Publish the native companion before the public package when release is approved.

One package would simplify publication but put the generated build and public surface under the same package boundary. Melos adds orchestration at this size without a required capability beyond pub workspaces and a small set of CI commands. Verify packaging and names before publication. [Pub workspace docs](https://dart.dev/tools/pub/workspaces)
