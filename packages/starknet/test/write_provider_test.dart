import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

final _maxFelt = Felt.fromBigInt(Felt.modulus - BigInt.one);
final _maxU64 = (BigInt.one << 64) - BigInt.one;
final _maxU128 = (BigInt.one << 128) - BigInt.one;

V3TransactionFields _fields([Iterable<Felt>? signature]) {
  final bounds = ResourceBounds(maxAmount: _maxU64, maxPricePerUnit: _maxU128);
  return V3TransactionFields(
    signature: TransactionSignature(signature ?? [_maxFelt, Felt.fromInt(0)]),
    nonce: Nonce.fromBigInt(BigInt.zero),
    resourceBounds: ResourceBoundsMapping(
      l1Gas: bounds,
      l1DataGas: bounds,
      l2Gas: bounds,
    ),
    tip: _maxU64,
    paymasterData: [],
    nonceDataAvailabilityMode: DataAvailabilityMode.l1,
    feeDataAvailabilityMode: DataAvailabilityMode.l2,
  );
}

BroadcastedInvokeTransactionV3 _invoke({
  Iterable<Felt>? signature,
  List<Felt>? proofFacts,
  String? proof,
}) => BroadcastedInvokeTransactionV3(
  common: _fields(signature),
  senderAddress: ContractAddress.fromHex('0x10'),
  calldata: Calldata([_maxFelt, Felt.fromInt(4)]),
  accountDeploymentData: [],
  proofFacts: proofFacts,
  proof: proof,
);

Future<RpcProvider> _provider(HttpServer server) async {
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: Uri.parse('http://127.0.0.1:${server.port}/rpc?key=fixture-secret'),
      allowLocalHttp: true,
      maxAttempts: 3,
      headers: {'authorization': 'Bearer fixture-auth'},
    ),
  );
  addTearDown(provider.dispose);
  return provider;
}

Future<Map<String, dynamic>> _body(HttpRequest request) async =>
    jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;

Future<void> _result(HttpRequest request, Map<String, String> result) async {
  request.response.write(
    jsonEncode({'jsonrpc': '2.0', 'id': 1, 'result': result}),
  );
  await request.response.close();
}

void main() {
  test('v3 input snapshots and unsigned limits', () {
    final signature = [Felt.fromInt(1)];
    final transaction = _invoke(signature: signature, proofFacts: []);
    signature.clear();
    expect(transaction.version.toCanonicalHex(), '0x3');
    expect(transaction.common.signature.values, hasLength(1));
    expect(
      () => transaction.common.signature.values.clear(),
      throwsUnsupportedError,
    );
    expect(transaction.proofFacts, isEmpty);
    expect(
      () => ResourceBounds(
        maxAmount: _maxU64 + BigInt.one,
        maxPricePerUnit: BigInt.zero,
      ),
      throwsRangeError,
    );
    expect(
      () => ResourceBounds(
        maxAmount: BigInt.zero,
        maxPricePerUnit: _maxU128 + BigInt.one,
      ),
      throwsRangeError,
    );
    expect(
      () => SierraEntryPoint(
        selector: EntryPointSelector.fromHex('1'),
        functionIdx: BigInt.from(-1),
      ),
      throwsRangeError,
    );
  });

  test(
    'typed invoke preserves variable signatures and optional proof',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final observed = <Map<String, dynamic>>[];
      server.listen((request) async {
        observed.add(await _body(request));
        await _result(request, {'transaction_hash': '0x123'});
      });
      final provider = await _provider(server);
      final signature = List<Felt>.generate(
        5000,
        (i) => i.isEven ? _maxFelt : Felt.fromInt(i),
      );
      final result = await provider.addInvokeTransaction(
        _invoke(signature: signature, proofFacts: [], proof: 'AAEC'),
      );
      expect(result.transactionHash, TransactionHash.fromHex('0x123'));
      final body = observed.single;
      expect(body['method'], 'starknet_addInvokeTransaction');
      final tx = (body['params'] as Map)['invoke_transaction'] as Map;
      expect(tx['signature'], signature.map((felt) => felt.toCanonicalHex()));
      expect(tx['calldata'], [_maxFelt.toCanonicalHex(), '0x4']);
      expect(tx['tip'], '0xffffffffffffffff');
      expect(tx['proof_facts'], []);
      expect(tx['proof'], 'AAEC');
      await provider.addInvokeTransaction(_invoke());
      final omitted =
          (observed.last['params'] as Map)['invoke_transaction'] as Map;
      expect(omitted.containsKey('proof'), isFalse);
      expect(omitted.containsKey('proof_facts'), isFalse);
    },
  );

  test('deploy and declare return typed results and preserve optional ABI', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final observed = <Map<String, dynamic>>[];
    final frames = <String>[];
    server.listen((request) async {
      final frame = await utf8.decoder.bind(request).join();
      frames.add(frame);
      final body = jsonDecode(frame) as Map<String, dynamic>;
      observed.add(body);
      await _result(request, {
        'transaction_hash': '0x5',
        if (body['method'] == 'starknet_addDeployAccountTransaction')
          'contract_address': '0x6'
        else
          'class_hash': '0x7',
      });
    });
    final provider = await _provider(server);
    final deploy = await provider.addDeployAccountTransaction(
      BroadcastedDeployAccountTransactionV3(
        common: _fields(),
        classHash: ClassHash.fromHex('0x8'),
        contractAddressSalt: Felt.fromInt(4),
        constructorCalldata: Calldata([_maxFelt, Felt.fromInt(9)]),
      ),
    );
    expect(deploy.contractAddress, ContractAddress.fromHex('0x6'));
    final deployment =
        (observed.removeAt(0)['params'] as Map)['deploy_account_transaction']
            as Map;
    expect(deployment['constructor_calldata'], [
      _maxFelt.toCanonicalHex(),
      '0x9',
    ]);
    expect(deployment['type'], 'DEPLOY_ACCOUNT');
    expect(deployment['class_hash'], '0x8');
    expect(deployment.containsKey('sender_address'), isFalse);
    expect(deployment.containsKey('account_deployment_data'), isFalse);

    const supplied = ' [ {"name": "é"} ] ';
    final program = [_maxFelt, Felt.fromInt(1), _maxFelt];
    for (final abi in [null, '', supplied]) {
      final result = await provider.addDeclareTransaction(
        BroadcastedDeclareTransactionV3(
          common: _fields(),
          senderAddress: ContractAddress.fromHex('0x10'),
          compiledClassHash: ClassHash.fromHex('0x44'),
          accountDeploymentData: [],
          contractClass: SierraClassForSubmission(
            sierraProgram: abi == supplied ? program : [_maxFelt],
            contractClassVersion: '0.1.0',
            entryPointsByType: EntryPointsByType(
              constructor: [],
              external: [
                SierraEntryPoint(
                  selector: EntryPointSelector.fromHex('0x11'),
                  functionIdx: _maxU64,
                ),
              ],
              l1Handler: [],
            ),
            abi: abi,
          ),
        ),
      );
      expect(result.classHash, ClassHash.fromHex('0x7'));
    }
    Map<String, dynamic> declaration(int index) =>
        (observed[index]['params'] as Map)['declare_transaction']
            as Map<String, dynamic>;
    final omitted = declaration(0);
    final empty = declaration(1);
    final withAbi = declaration(2);
    expect(omitted.containsKey('class_hash'), isFalse);
    expect((omitted['contract_class'] as Map).containsKey('abi'), isFalse);
    expect((empty['contract_class'] as Map).remove('abi'), '');
    expect(empty, omitted);
    final suppliedClass = withAbi['contract_class'] as Map;
    expect(suppliedClass['abi'], supplied);
    expect(suppliedClass['sierra_program'], hasLength(program.length));
    expect(
      (suppliedClass['sierra_program'] as List).last,
      _maxFelt.toCanonicalHex(),
    );
    final entry =
        ((suppliedClass['entry_points_by_type'] as Map)['EXTERNAL'] as List)
                .single
            as Map;
    // function_idx is a JSON integer. Decode through Dart's JSON parser only for
    // its shape. Exact unsigned 64-bit JSON is also asserted at the wire below.
    expect(entry['selector'], '0x11');
    expect(frames.last, contains('"function_idx":18446744073709551615'));
  });

  test('Dart distinguishes rejected, unknown and not sent attempts', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var requests = 0;
    server.listen((request) async {
      await _body(request);
      requests++;
      final response = request.response;
      if (requests == 1) {
        response.write(
          '{"jsonrpc":"2.0","id":1,"error":{"code":59,"message":"Duplicate transaction","data":null}}',
        );
      } else if (requests == 2) {
        response.write(
          '{"jsonrpc":"2.0","id":1,"error":{"code":-5000,"message":"fixture-auth","data":{"next":18446744073709551616,"flag":true,"signature":["0x1"]}}}',
        );
      } else {
        response.statusCode = 503;
        response.headers.set('retry-after', 0);
      }
      await response.close();
    });
    final provider = await _provider(server);
    Future<StarknetException> invokeError(
      BroadcastedInvokeTransactionV3 tx,
    ) async {
      try {
        await provider.addInvokeTransaction(tx);
      } on StarknetException catch (error) {
        return error;
      }
      throw StateError('Expected submission error');
    }

    final local = await invokeError(_invoke(proof: '%%%'));
    expect(local.submissionOutcome, SubmissionOutcome.notSent);
    expect(requests, 0);
    final duplicate = await invokeError(_invoke());
    expect(duplicate.submissionOutcome, SubmissionOutcome.rejected);
    expect(
      duplicate.submissionRejection,
      SubmissionRejection.duplicateTransaction,
    );
    expect(duplicate.submissionRpcDetails!.hasData, isTrue);
    expect(duplicate.submissionRpcDetails!.data, isNull);
    final unknown = await invokeError(_invoke());
    expect(unknown.submissionOutcome, SubmissionOutcome.unknown);
    expect(unknown.rpcCode, -5000);
    expect(unknown.toString(), isNot(contains('fixture-auth')));
    final details = unknown.submissionRpcDetails!;
    expect(details.message, '[redacted]');
    expect(details.redacted, isTrue);
    final data = details.data as Map;
    expect(data['flag'], isTrue);
    expect((data['next'] as SubmissionRpcNumber).text, '18446744073709551616');
    expect(data.containsKey('signature'), isFalse);
    final gateway = await invokeError(_invoke());
    expect(gateway.httpStatus, 503);
    expect(gateway.submissionOutcome, SubmissionOutcome.unknown);
    expect(requests, 3);
    await provider.dispose();
    expect(
      (await invokeError(_invoke())).submissionOutcome,
      SubmissionOutcome.notSent,
    );
  });
}
