# Shared example setup

Examples that write to the chain use an isolated Devnet restored from the pinned workspace snapshot. The setup obtains the development accounts from that node and closes the provider and node when a program finishes.

The shared Dart helper lives at `examples/dart_cli/bin/examples/local_devnet.dart`. Run the examples from the repository root, where the toolchain and fixtures can be located.

{{ dart-example:local_devnet }}

