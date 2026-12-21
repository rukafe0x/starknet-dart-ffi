import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';

import 'devnet_config.dart';
import 'devnet_rpc.dart';
import 'fixture_account.dart';
import 'snapshot_manager.dart';

Future<void> deployContracts(DevnetRpc rpc, Snapshot target) async {
  final accounts = await rpc.accounts();
  final owner = ContractAddress.fromHex(accounts.first['address']);
  final signer = await localSigner(accounts.first);
  try {
    final provider = await RpcProvider.open(
      RpcProviderOptions(
        url: rpc.endpoint,
        allowLocalHttp: true,
        verifyRpcVersion: true,
      ),
    );
    final engine = TransactionEngine(provider: provider);
    try {
      Future<void> execute(TransactionDraft draft) async {
        final sent = await engine.execute(
          draft,
          signer: signer,
          signatureEncoder: encode,
        );
        await sent.waitForReceipt();
        await rpc.mined(sent.transactionHash.toCanonicalHex());
      }

      final pinned = readJson(artifactManifest);
      final contracts = <String, dynamic>{};
      final defs = [
        ('counter', 1, <Felt>[], ['get_current_count', 'increment']),
        // Preserve the pinned snapshot history and the sender nonce used by
        // the signed RPC vectors. Hello has no dedicated smoke checks.
        ('hello', 2, [Felt.fromHex('0x49276d2068657265')], ['get_name', 'sum']),
        (
          'myToken',
          3,
          [
            Felt.fromBigInt(BigInt.from(10).pow(27)),
            Felt.fromInt(0),
            Felt.fromBigInt(owner.toBigInt()),
          ],
          ['total_supply', 'balance_of'],
        ),
        ('l2Receiver', 4, <Felt>[], ['get_count']),
      ];
      Future<void> checkNonce(int n) async => require(
        await provider.getNonce(
              blockId: BlockId.latest,
              contractAddress: owner,
            ) ==
            Nonce.fromBigInt(BigInt.from(n)),
        'Unexpected fixture owner nonce',
      );
      await checkNonce(0);
      for (final (name, salt, args, names) in defs) {
        final spec = pinned['contracts'][name];
        final base = '$artifacts/${spec['artifact']}';
        String artifact(String suffix, String checksum) {
          final f = '$base.$suffix.json';
          require(
            digest(f) == spec[checksum],
            'Artifact checksum mismatch for $name',
          );
          return File(f).readAsStringSync();
        }

        final sierra = artifact('contract_class', 'sierraSha256');
        final compiled = await compiledClassHash(
          artifact('compiled_contract_class', 'casmSha256'),
          algorithm: CompiledClassHashAlgorithm.blake2s,
        );
        final classHash = await sierraClassHash(sierra);
        await execute(
          DeclareV3Builder(
            senderAddress: owner,
            contractClass: await SierraClassForSubmission.fromArtifact(sierra),
            compiledClassHash: compiled,
          ),
        );
        final call = [
          Felt.fromBigInt(classHash.toBigInt()),
          Felt.fromInt(salt),
          Felt.fromInt(0),
          Felt.fromInt(args.length),
          ...args,
        ];
        // The pinned Devnet Cairo 1 account executes one non-unique UDC call.
        await execute(
          InvokeV3Builder(
            senderAddress: owner,
            calldata: Calldata([
              Felt.fromInt(1),
              Felt.fromHex(
                '0x2ceed65a4bd731034c01113685c831b01c15d7d432f71afb1cf1634b53a2125',
              ),
              Felt.fromHex(
                '0x2730079d734ee55315f4f141eaed376bddd8c2133523d223a344c5604e0f7f8',
              ),
              Felt.fromInt(call.length),
              ...call,
            ]),
          ),
        );
        final address = await calculateContractAddress(
          salt: Felt.fromInt(salt),
          classHash: classHash,
          constructorCalldata: Calldata(args),
        );
        require(
          await provider.getClassHashAt(
                blockId: BlockId.latest,
                contractAddress: address,
              ) ==
              classHash,
          'Deployment mismatch for $name',
        );
        contracts[name] = {
          'address': address.toCanonicalHex(),
          'classHash': classHash.toCanonicalHex(),
          'compiledClassHash': compiled.toCanonicalHex(),
          'selectors': {
            for (final n in names)
              n: (await selectorFromName(n)).toCanonicalHex(),
          },
        };
      }
      await checkNonce(8);
      await File(target.manifest).writeAsString(
        jsonEncode({
          'rpcVersion': rpcVersion,
          'sourceCommit': pinned['sourceCommit'],
          'owner': owner.toCanonicalHex(),
          'contracts': contracts,
        }),
      );
    } finally {
      await engine.dispose();
      await provider.dispose();
    }
  } finally {
    await signer.dispose();
  }
}
