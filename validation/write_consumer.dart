import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, dynamic>;

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

String hex(String value) => '0x${BigInt.parse(value).toRadixString(16)}';

Future<void> main(List<String> args) async {
  final [endpoint, scratch, cli, fixtureDir] = args;
  final uri = Uri.parse(endpoint);
  check(
    uri.host == '127.0.0.1' && uri.scheme == 'http',
    'Expected isolated Devnet',
  );
  final client = HttpClient()..findProxy = (_) => 'DIRECT';
  final fixture = jsonDecode(
    await File('$fixtureDir/packaging_vectors.json').readAsString(),
  ) as Json;
  final artifact =
      jsonDecode(await File('$scratch/class.sierra').readAsString()) as Json;
  final contract = {
    for (final field in [
      'contract_class_version',
      'sierra_program',
      'entry_points_by_type',
    ])
      field: artifact[field],
    'abi': jsonEncode(artifact['abi']),
  };
  Json tx(String name) {
    final value = Map<String, dynamic>.from(fixture[name]['valid']);
    if (value['type'] == 'DECLARE') value['contract_class'] = contract;
    return value;
  }

  Future<dynamic> rpc(String method, [Object params = const []]) async {
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': 1,
        'method': method,
        'params': params,
      }),
    );
    final res = await req.close();
    final body = jsonDecode(await utf8.decoder.bind(res).join());
    check(
      body['id'] == 1 && body.containsKey('result'),
      'Devnet $method failed',
    );
    return body['result'];
  }

  Future<ProcessResult> submit(Json input) async {
    final file = File('$scratch/prepared.json');
    await file.writeAsString(jsonEncode(input));
    return Process.run(cli, [
      '--submit',
      file.path,
      endpoint,
    ]).timeout(const Duration(seconds: 90));
  }

  Future<void> rejected(String label, Json input, List<int> codes) async {
    final result = await submit(input);
    final msg = result.stderr.toString();
    final code = int.tryParse(
      RegExp(r', (-?\d+)\)').firstMatch(msg)?.group(1) ?? '',
    );
    check(
      result.exitCode == 1 &&
          msg.contains('Submission rejected') &&
          codes.contains(code),
      '$label unexpected rejection ($code)',
    );
  }

  Future<void> confirmed(String name) async {
    final hash = fixture[name]['hash'] as String;
    final input = tx(name);
    final result = await submit(input);
    check(
      result.exitCode == 0 &&
          result.stdout.toString().split('\n').contains('Submitted $hash'),
      '$name submit failed',
    );
    await rpc('devnet_createBlock', {});
    final inspect = await Process.run(cli, [
      '--inspect',
      hash,
      endpoint,
    ]).timeout(const Duration(seconds: 90));
    check(
      inspect.exitCode == 0 &&
          inspect.stdout.toString().contains(
            'Status TransactionStatusAcceptedOnL2',
          ) &&
          RegExp(
            r'^Receipt \w+$',
            multiLine: true,
          ).hasMatch(inspect.stdout.toString()),
      '$name inspect failed',
    );
    final p = {'transaction_hash': hash};
    final receipt = await rpc('starknet_getTransactionReceipt', p);
    check(
      receipt['execution_status'] == 'SUCCEEDED' &&
          hex(receipt['transaction_hash']) == hash &&
          (await rpc('starknet_getTransactionStatus', p))['finality_status'] ==
              'ACCEPTED_ON_L2' &&
          (await rpc('starknet_getTransactionByHash', p))['type'] ==
              input['type'],
      '$name transaction mismatch',
    );
  }

  try {
    check(
      await rpc('starknet_specVersion') == '0.10.2' &&
          hex(await rpc('starknet_chainId')) == fixture['chainId'],
      'Unexpected network',
    );
    await rejected(
      'signature',
      {
        ...tx('invoke'),
        'signature': ['0x0', '0x0'],
      },
      [55],
    );
    await rejected('low bounds', tx('lowFee'), [53, 65]);
    check(
      (await submit({
            ...tx('invoke'),
            'version': '0x100000000000000000000000000000003',
          })).exitCode ==
          64,
      'Expected query rejection',
    );
    await confirmed('invoke');
    await rejected('duplicate', tx('invoke'), [52, 59]);
    await rejected('stale nonce', tx('stale'), [52]);
    await rejected('compiled hash', tx('wrongClass'), [60]);
    await confirmed('declare');
    final declaration = await rpc('starknet_getTransactionByHash', {
      'transaction_hash': fixture['declare']['hash'],
    });
    final declared = await rpc('starknet_getClass', {
      'block_id': 'latest',
      'class_hash': declaration['class_hash'],
    });
    check(
      declared['sierra_program'].length == artifact['sierra_program'].length,
      'Declared program mismatch',
    );
    await rejected('already declared', tx('alreadyDeclared'), [51]);
    await rejected('unfunded deploy', tx('unfunded'), [54]);
    final address = fixture['deploy']['address'];
    // Preserve the numeric amount beyond signed 64-bit range.
    final req = await client.postUrl(uri);
    req.headers.contentType = ContentType.json;
    req.write(
      '{"jsonrpc":"2.0","id":1,"method":"devnet_mint","params":{"address":${jsonEncode(address)},"amount":100000000000000000000,"unit":"FRI"}}',
    );
    check(
      jsonDecode(await utf8.decoder.bind(await req.close()).join())
          .containsKey('result'),
      'Mint failed',
    );
    await rpc('devnet_createBlock', {});
    await confirmed('deploy');
    check(
      hex(
            await rpc('starknet_getClassHashAt', {
              'block_id': 'latest',
              'contract_address': address,
            }),
          ) ==
          hex(fixture['accountClass']),
      'Deployment class mismatch',
    );
  } finally {
    client.close(force: true);
  }
}
