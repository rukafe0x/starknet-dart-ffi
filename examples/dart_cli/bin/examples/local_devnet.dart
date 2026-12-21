import 'dart:io';

import 'package:starknet/starknet.dart';

import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/fixture_account.dart';
import '../../tool/devnet/snapshot_manager.dart';

final class Demo {
  Demo(this.node, this.provider, this.engine);
  final DevnetManager node;
  final RpcProvider provider;
  final TransactionEngine engine;
  final _cleanup = <Future<void> Function()>[];

  void own(Future<void> Function() dispose) => _cleanup.add(dispose);

  ContractAddress address(String name) => ContractAddress.fromHex(
    node.contracts['contracts'][name]['address'] as String,
  );

  Future<Account> account(int index) async {
    final fixture = (await node.rpc.accounts())[index];
    final signer = await localSigner(fixture);
    own(signer.dispose);
    final account = await Account.connect(
      engine: engine,
      address: ContractAddress.fromHex(fixture['address'] as String),
      chainId: await provider.chainId(),
      signer: signer,
      profile: const OpenZeppelinAccountProfile(),
    );
    own(account.dispose);
    return account;
  }

  Future<ContractArtifact> nftArtifact() => ContractArtifact.fromJson(
    sierra: File('$cairo/phase6/Phase6Nft.contract_class.json')
        .readAsStringSync(),
    casm: File('$cairo/phase6/Phase6Nft.compiled_contract_class.json')
        .readAsStringSync(),
    algorithm: CompiledClassHashAlgorithm.blake2s,
  );

  Future<SubmittedTransaction> declareAuxiliary(Account account) async {
    final artifact = File(verifiedSierra()).readAsStringSync();
    final contractClass = await SierraClassForSubmission.fromArtifact(artifact);
    final compiledClassHash = ClassHash.fromHex(
      readJson('$fixtures/write/manifest.json')['compiledClassHash'] as String,
    );
    final prepared = await account.prepareDeclare(
      contractClass: contractClass,
      compiledClassHash: compiledClassHash,
    );
    print('Prepared declaration: ${prepared.request.digest}');
    return account.declare(
      contractClass: contractClass,
      compiledClassHash: compiledClassHash,
    );
  }
}

Future<void> withDevnet(Future<void> Function(Demo) run) async {
  final node = await DevnetManager.start();
  try {
    final provider = await RpcProvider.open(
      RpcProviderOptions(
        url: node.rpc.endpoint,
        allowLocalHttp: true,
        verifyRpcVersion: true,
      ),
    );
    try {
      final engine = TransactionEngine(provider: provider);
      final demo = Demo(node, provider, engine);
      try {
        await run(demo);
      } finally {
        try {
          for (final dispose in demo._cleanup.reversed) {
            await dispose();
          }
        } finally {
          await engine.dispose();
        }
      }
    } finally {
      await provider.dispose();
    }
  } finally {
    await node.close();
  }
}

void check(bool success, String description) {
  if (!success) throw StateError(description);
  print(description);
}

Future<TransactionReceiptWithBlockInfo> showReceipt(
  SubmittedTransaction tx,
) async {
  final receipt = await tx.waitForReceipt();
  final (status, result) = switch (receipt.receipt) {
    TransactionReceiptInvoke(:final value) => (
      value.finalityStatus,
      value.executionResult,
    ),
    TransactionReceiptDeclare(:final value) => (
      value.finalityStatus,
      value.executionResult,
    ),
    TransactionReceiptDeployAccount(:final value) => (
      value.finalityStatus,
      value.executionResult,
    ),
    _ => throw StateError('Unexpected receipt type'),
  };
  print('Transaction ${tx.transactionHash} reached ${status.name}');
  check(result is ExecutionResultSucceeded, 'Execution succeeded');
  return receipt;
}

void showCall(String name, FunctionCall call) => print(
  '$name to ${call.contractAddress}, selector ${call.entryPointSelector}, calldata ${call.calldata.values}',
);
