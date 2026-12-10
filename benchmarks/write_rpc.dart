import 'dart:io';

import 'package:starknet/starknet.dart';

import 'http_rpc.dart' show timing;

V3TransactionFields fields(List<Felt> signature) {
  final bounds = ResourceBounds(
    maxAmount: BigInt.from(1000),
    maxPricePerUnit: BigInt.from(1000),
  );
  return V3TransactionFields(
    signature: TransactionSignature(signature),
    nonce: Nonce.fromHex('0x0'),
    resourceBounds: ResourceBoundsMapping(
      l1Gas: bounds,
      l1DataGas: bounds,
      l2Gas: bounds,
    ),
    tip: BigInt.zero,
    paymasterData: [],
    nonceDataAvailabilityMode: DataAvailabilityMode.l1,
    feeDataAvailabilityMode: DataAvailabilityMode.l1,
  );
}

Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  var wireBytes = 0;
  server.listen((request) async {
    wireBytes = request.contentLength;
    await request.drain<void>();
    request.response.write(
      '{"jsonrpc":"2.0","id":1,"result":{"transaction_hash":"0x1",'
      '"class_hash":"0x2","contract_address":"0x3"}}',
    );
    await request.response.close();
  });
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: Uri.parse('http://127.0.0.1:${server.port}/rpc'),
      allowLocalHttp: true,
    ),
  );
  final max = Felt.fromBigInt(Felt.modulus - BigInt.one);
  final address = ContractAddress.fromHex('0x1');
  final hash = ClassHash.fromHex('0x2');
  final compact = fields([max, max]);
  Future<InvokeTransactionResult> Function() invoke(
    int signature,
    int calldata,
  ) {
    final tx = BroadcastedInvokeTransactionV3(
      common: fields(List.filled(signature, max)),
      senderAddress: address,
      calldata: Calldata(List.filled(calldata, max)),
      accountDeploymentData: [],
    );
    return () => provider.addInvokeTransaction(tx);
  }

  final deploy = BroadcastedDeployAccountTransactionV3(
    common: compact,
    classHash: hash,
    contractAddressSalt: max,
    constructorCalldata: Calldata(List.filled(12000, max)),
  );
  final declare = BroadcastedDeclareTransactionV3(
    common: compact,
    senderAddress: address,
    compiledClassHash: hash,
    accountDeploymentData: [],
    contractClass: SierraClassForSubmission(
      sierraProgram: List.filled(45000, max),
      contractClassVersion: '0.1.0',
      entryPointsByType: EntryPointsByType(
        constructor: [],
        external: [],
        l1Handler: [],
      ),
      abi: '[]',
    ),
  );
  Future<void> sample(String label, Future<Object> Function() operation) async {
    for (var i = 0; i < 3; i++) {
      await operation();
    }
    final times = <double>[];
    for (var i = 0; i < 20; i++) {
      final time = Stopwatch()..start();
      await operation();
      times.add(time.elapsedTicks * 1e6 / time.frequency);
    }
    stdout.writeln('$label ($wireBytes bytes, 20): ${timing(times)}');
  }

  try {
    stdout.writeln(
      '${Platform.operatingSystem} Dart ${Platform.version.split(' ').first}',
    );
    stdout.writeln(
      'Synthetic signature vectors, loopback response, end-to-end Dart/FFI/HTTP',
    );
    await sample('Invoke, two signature felts', invoke(2, 2));
    await sample('Invoke, 16 signature felts', invoke(16, 2));
    await sample('Invoke, synthetic Direct-sized 31 felts', invoke(31, 2));
    await sample('Invoke, synthetic Hint-sized 60 felts', invoke(60, 2));
    await sample('Invoke, 12000 calldata felts', invoke(2, 12000));
    await sample(
      'Deploy, 12000 constructor felts',
      () => provider.addDeployAccountTransaction(deploy),
    );
    await sample(
      'Declare, 45000 Sierra felts',
      () => provider.addDeclareTransaction(declare),
    );
    for (final concurrency in [1, 4, 16]) {
      var accepted = 0;
      var bounded = 0;
      final time = Stopwatch()..start();
      for (var batch = 0; batch < 5; batch++) {
        await Future.wait(
          List.generate(concurrency, (_) async {
            try {
              await provider.addDeclareTransaction(declare);
              accepted++;
            } on StarknetException catch (error) {
              if (error.kind != FailureKind.overflow ||
                  error.submissionOutcome != SubmissionOutcome.notSent) {
                rethrow;
              }
              bounded++;
            }
          }),
        );
      }
      stdout.writeln(
        'Declare concurrency $concurrency: $accepted accepted, $bounded bounded, ${time.elapsedMilliseconds} ms',
      );
    }
    stdout.writeln('Process peak RSS: ${ProcessInfo.maxRss} bytes');
  } finally {
    await provider.dispose();
    await server.close(force: true);
  }
}
