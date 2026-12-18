import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

final class RemoteSigner implements Signer {
  @override
  SignerCapabilities get capabilities =>
      const SignerCapabilities(interactive: true);
  @override
  Future<void> dispose() async {}
  @override
  Future<PublicKey> publicKey() async =>
      PublicKey(const SignatureScheme('test'), Uint8List(100));
  @override
  Future<Signature> sign(SigningRequest request) async =>
      Signature(const SignatureScheme('test'), Uint8List(900));
}

final class InteractiveSigner extends RemoteSigner {
  final prompted = Completer<void>();
  final answer = Completer<Signature>();
  @override
  Future<Signature> sign(SigningRequest request) {
    prompted.complete();
    return answer.future;
  }
}

void main() {
  late HttpServer server;
  late TransactionEngine engine;
  late RpcProvider provider;
  late InvokeV3Builder draft;
  late List<Map<String, dynamic>> calls;
  final sender = ContractAddress.fromHex('0x1');
  final bound = ResourceBounds(
    maxAmount: BigInt.from(10),
    maxPricePerUnit: BigInt.one,
  );
  final bounds = ResourceBoundsMapping(
    l1Gas: bound,
    l2Gas: bound,
    l1DataGas: bound,
  );
  final options = TransactionOptions(resourceBounds: bounds);
  final remote = RemoteSigner();
  TransactionSignature encode(SigningRequest request, Signature signature) {
    expect(signature.bytes.length, 900);
    return TransactionSignature([
      Felt.fromInt(1),
      Felt.fromInt(2),
      Felt.fromInt(3),
    ]);
  }

  Future<SubmittedTransaction> send() => engine.execute(
    draft,
    signer: remote,
    signatureEncoder: encode,
    options: options,
  );
  setUp(() async {
    calls = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    provider = await RpcProvider.open(
      RpcProviderOptions(
        url: Uri.parse('http://127.0.0.1:${server.port}'),
        allowLocalHttp: true,
        maxAttempts: 3,
      ),
    );
    addTearDown(provider.dispose);
    engine = TransactionEngine(provider: provider);
    addTearDown(engine.dispose);
    draft = InvokeV3Builder(
      senderAddress: sender,
      calldata: Calldata([Felt.fromInt(1)]),
    );
  });
  void serve(Object Function(String method) answer) {
    server.listen((request) async {
      final body = jsonDecode(
        await utf8.decoder.bind(request).join(),
      ) as Map<String, dynamic>;
      calls.add(body);
      final result = switch (body['method']) {
        'starknet_chainId' => '0x1',
        'starknet_getNonce' => '0x0',
        final String other => answer(other),
        _ => throw StateError('Missing method'),
      };
      if (result == 'lost') {
        request.response.statusCode = 503;
      } else {
        request.response.write(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': body['id'],
            if (result is int)
              'error': {
                'code': result,
                'message': 'untrusted',
                'data': {'transaction_index': 2},
              }
            else
              'result': result,
          }),
        );
      }
      await request.response.close();
    });
  }

  test('reconcile lost response by hash without resending', () async {
    serve(
      (method) => method == 'starknet_addInvokeTransaction'
          ? 'lost'
          : {'finality_status': 'RECEIVED'},
    );
    final submission = await send();
    expect(
      calls.last['params']['transaction_hash'],
      submission.transactionHash.toCanonicalHex(),
    );
    expect(
      calls.where((c) => c['method'] == 'starknet_addInvokeTransaction'),
      hasLength(1),
    );
    expect(
      calls.firstWhere(
        (c) => c['method'] == 'starknet_addInvokeTransaction',
      )['params']['invoke_transaction']['signature'],
      ['0x1', '0x2', '0x3'],
    );
  });
  test('reconcile nonce held across unresolved submissions and released explicitly', () async {
    serve((method) => method == 'starknet_addInvokeTransaction' ? 'lost' : 29);
    final hashes = <TransactionHash>[];
    for (var i = 0; i < 2; i++) {
      try {
        await send();
        fail('expected unresolved response');
      } on UncertainSubmission catch (e) {
        hashes.add(e.transactionHash);
      }
    }
    expect(hashes.first, hashes.last);
    expect(
      calls.where((c) => c['method'] == 'starknet_addInvokeTransaction'),
      hasLength(1),
    );
    await engine.resolvePending(sender, hashes.first, accepted: false);
    await expectLater(send(), throwsA(isA<UncertainSubmission>()));
    expect(
      calls.where((c) => c['method'] == 'starknet_addInvokeTransaction'),
      hasLength(2),
    );
  });
  test('tracking timeout and cancellation do not close the provider', () async {
    serve((_) => 29);
    final tracked = engine.track(TransactionHash.fromHex('0x1'));
    await expectLater(
      tracked.waitForReceipt(
        options: const TransactionWaitOptions(
          timeout: Duration(milliseconds: 40),
        ),
      ),
      throwsA(isA<TimeoutException>()),
    );
    final token = TransactionCancellation()..cancel();
    await expectLater(
      tracked.waitForReceipt(cancellation: token),
      throwsA(isA<TransactionCancelled>()),
    );
    await expectLater(
      engine.execute(
        draft,
        signer: remote,
        signatureEncoder: encode,
        cancellation: token,
      ),
      throwsA(isA<TransactionCancelled>()),
    );
    expect(await provider.chainId(), ChainId.fromHex('0x1'));
  });
  test('cancelling an unanswered signing request releases the nonce', () async {
    serve((_) => 52);
    final token = TransactionCancellation();
    final interactive = InteractiveSigner();
    final result = engine.execute(
      draft,
      signer: interactive,
      signatureEncoder: encode,
      options: options,
      cancellation: token,
    );
    await interactive.prompted.future;
    token.cancel();
    await expectLater(result, throwsA(isA<TransactionCancelled>()));
    expect(
      calls.any((c) => c['method'] == 'starknet_addInvokeTransaction'),
      isFalse,
    );
    await expectLater(send(), throwsA(isA<StarknetException>()));
  });
  test('fee policy caps', () {
    const policy = FeePolicy();
    policy.check(bounds, BigInt.zero);
    expect(
      () => FeePolicy(maxFee: BigInt.from(29)).check(bounds, BigInt.zero),
      throwsRangeError,
    );
  });
  test('query flags, transaction index and initial reads', () async {
    serve(
      (method) => method == 'starknet_estimateFee'
          ? 41
          : {'simulated_transactions': [], 'initial_reads': {}},
    );
    final query = await draft.prepareQuery(
      chainId: ChainId.fromHex('0x1'),
      nonce: Nonce.fromBigInt(BigInt.zero),
      resourceBounds: bounds,
    );
    await expectLater(
      provider.estimateFee(
        transactions: [query.forEstimation()],
        blockId: BlockId.latest,
        flags: {EstimateFeeFlag.skipValidate},
      ),
      throwsA(
        isA<StarknetException>().having(
          (e) => e.transactionIndex,
          'index',
          BigInt.two,
        ),
      ),
    );
    expect(
      calls.last['params']['request'].single['version'],
      '0x100000000000000000000000000000003',
    );
    expect(calls.last['params']['simulation_flags'], ['SKIP_VALIDATE']);
    final result = await provider.simulateTransactions(
      transactions: [],
      blockId: BlockId.latest,
      flags: {SimulationFlag.returnInitialReads, SimulationFlag.skipFeeCharge},
    );
    expect(result.initialReads, isNotNull);
    expect(calls.last['params']['simulation_flags'], [
      'SKIP_FEE_CHARGE',
      'RETURN_INITIAL_READS',
    ]);
  });
}
