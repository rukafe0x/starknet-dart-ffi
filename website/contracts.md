# Contracts and accounts

Load the ABI from an existing Sierra artifact or fetch it from a deployed Cairo 1 contract. A read only needs a provider and a contract address.

```dart
final counter = await Contract.fromAddress(
  address: counterAddress,
  provider: provider,
);

final count = (await counter.call('get_current_count')).single as BigInt;
```

## Execute calls through an account

Use `prepareCall` to build one call at a time. Submit the calls together through an account connected to the same provider. Wait for the receipt and inspect the execution result.

```dart
final increment = await counter.prepareCall('increment');
final submission = await account.execute([increment]);
final receipt = await submission.waitForReceipt();
```

The SDK provides `ERC20` and `ERC721` wrappers over the same contract API. Decode events from receipts or paginated RPC results with `Contract.decodeEvent`.

## Declare and deploy a contract

Load compiled Sierra and CASM JSON with `ContractArtifact.fromJson`. Wait for a successful `Account.declare` receipt, then call `Account.deployContract` with constructor arguments and a salt. Call `waitForContract` on the deployment handle to verify the UDC deployment and open the contract.

## Sign messages and authorize another account

`TypedData` supports SNIP-12 revisions 0 and 1. An account with a compatible signer can sign and verify typed messages. The supported OpenZeppelin account also supports SNIP-9 v2. An outside execution request binds the caller, nonce, time window, and calls. The submitting account pays fees and uses its own transaction nonce.

Use Devnet test keys and test funds. See the [account tests](https://github.com/rukafe0x/starknet-dart-ffi/blob/main/examples/dart_cli/test/integration/account_test.dart), [contract tests](https://github.com/rukafe0x/starknet-dart-ffi/blob/main/examples/dart_cli/test/integration/phase6_test.dart), and [security guidance](security-design.md).

