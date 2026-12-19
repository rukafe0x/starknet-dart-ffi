import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/accounts.dart';
import 'package:test/test.dart';

final class _External implements Signer {
  @override
  SignerCapabilities get capabilities =>
      const SignerCapabilities(interactive: true);
  @override
  Future<void> dispose() async {}
  @override
  Future<PublicKey> publicKey() async =>
      PublicKey(const SignatureScheme('external'), Uint8List(96));
  @override
  Future<Signature> sign(SigningRequest request) async {
    if (request.purpose == SigningPurpose.query) {
      throw const TransactionCancelled();
    }
    return Signature(const SignatureScheme('external'), Uint8List(900));
  }
}

final class _Profile implements AccountProfile {
  @override
  ClassHash get classHash => ClassHash.fromHex('0x2');
  @override
  Set<AccountOperation> get supportedOperations => const {
    AccountOperation.invoke,
  };
  @override
  bool requiresQuerySignature(AccountOperation operation) => true;
  @override
  Future<void> verifySigner(Account account) async {
    expect((await account.signer.publicKey()).bytes.length, 96);
  }

  @override
  Future<Calldata> constructorCalldata(PublicKey publicKey) =>
      throw UnsupportedError('deploy');
  @override
  Future<Calldata> encodeCalls(List<FunctionCall> calls) async =>
      calls.single.calldata;
  @override
  TransactionSignature encodeSignature(
    SigningRequest request,
    Signature signature,
  ) {
    expect(signature.bytes.length, 900);
    return TransactionSignature([
      Felt.fromInt(1),
      Felt.fromInt(2),
      Felt.fromInt(3),
    ]);
  }
}

void main() {
  const oz = OpenZeppelinAccountProfile();
  final address = ContractAddress.fromHex('0x1');
  final chain = ChainId.fromHex('0x3');
  final call = FunctionCall(
    contractAddress: address,
    entryPointSelector: EntryPointSelector.fromHex('0x2'),
  );
  final bound = ResourceBounds(
    maxAmount: BigInt.from(10),
    maxPricePerUnit: BigInt.one,
  );
  final bounds = ResourceBoundsMapping(
    l1Gas: bound,
    l2Gas: bound,
    l1DataGas: bound,
  );
  final nonce = Nonce.fromBigInt(BigInt.from(7));

  test('Cairo array preserves empty and nonempty calls in order', () async {
    final second = FunctionCall(
      contractAddress: address,
      entryPointSelector: EntryPointSelector.fromHex('0x5'),
      calldata: [Felt.fromInt(6), Felt.fromInt(7)],
    );
    expect(
      (await oz.encodeCalls([call])).values,
      [1, 1, 2, 0].map(Felt.fromInt),
    );
    expect(
      (await oz.encodeCalls([call, second])).values,
      [2, 1, 2, 0, 1, 5, 2, 6, 7].map(Felt.fromInt),
    );
    await expectLater(oz.encodeCalls([]), throwsArgumentError);
  });

  test(
    'OpenZeppelin uses one key felt and two ordered signature felts',
    () async {
      final key = PublicKey(SignatureScheme.stark, Felt.fromInt(8).bytes);
      expect((await oz.constructorCalldata(key)).values, [Felt.fromInt(8)]);
      final draft = InvokeV3Builder(
        senderAddress: address,
        calldata: call.calldata,
      );
      final prepared = await draft.finalize(
        chainId: chain,
        nonce: nonce,
        resourceBounds: bounds,
      );
      final bytes = Uint8List(64)
        ..[31] = 9
        ..[63] = 10;
      final signature = oz.encodeSignature(
        prepared.request,
        Signature(SignatureScheme.stark, bytes),
      );
      expect(signature.values, [Felt.fromInt(9), Felt.fromInt(10)]);
      expect(
        () => oz.encodeSignature(
          prepared.request,
          Signature(SignatureScheme.stark, Uint8List(63)),
        ),
        throwsArgumentError,
      );
      await expectLater(
        oz.constructorCalldata(await _External().publicKey()),
        throwsArgumentError,
      );
    },
  );

  test('generic account accepts external key formats and preserves explicit options', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = jsonDecode(await utf8.decoder.bind(request).join());
      final result = switch (body['method']) {
        'starknet_chainId' => '0x3',
        'starknet_getClassHashAt' => '0x2',
        _ => throw StateError('Unexpected RPC'),
      };
      request.response.write(
        jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
      );
      await request.response.close();
    });
    final provider = await RpcProvider.open(
      RpcProviderOptions(
        url: Uri.parse('http://127.0.0.1:${server.port}'),
        allowLocalHttp: true,
      ),
    );
    addTearDown(provider.dispose);
    final engine = TransactionEngine(provider: provider);
    addTearDown(engine.dispose);
    final account = await Account.connect(
      engine: engine,
      address: address,
      profile: _Profile(),
      signer: _External(),
      chainId: chain,
    );
    await expectLater(account.deploy(), throwsUnsupportedError);
    // The profile requires a signed query. Respect an external signer's refusal
    // before requesting an estimate. Explicit bounds below skip the query.
    await expectLater(
      account.prepareInvoke([call], options: TransactionOptions(nonce: nonce)),
      throwsA(isA<TransactionCancelled>()),
    );
    await expectLater(
      account.execute([
        call,
      ], options: TransactionOptions(chainId: ChainId.fromHex('0x4'))),
      throwsA(isA<StarknetException>()),
    );
    final prepared = await account.prepareInvoke(
      [call],
      options: TransactionOptions(nonce: nonce, resourceBounds: bounds),
      v3Options: V3Options(tip: BigInt.one),
    );
    final signed = await engine.sign(
      prepared,
      signer: account.signer,
      signatureEncoder: account.profile.encodeSignature,
    );
    expect(signed.transaction.common.nonce, nonce);
    expect(signed.transaction.common.tip, BigInt.one);
    expect(signed.transaction.common.signature.values.length, 3);
  });
}
