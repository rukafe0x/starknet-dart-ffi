import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'devnet_config.dart';

String hex(String value) => '0x${BigInt.parse(value).toRadixString(16)}';

// Test control plane only. Assertions use the SDK's public RpcProvider.
class DevnetRpc {
  DevnetRpc(int port) : endpoint = Uri.http('127.0.0.1:$port', '/rpc') {
    require(port > 0 && port <= 65535, 'Invalid Devnet port');
  }
  final Uri endpoint;

  Future<dynamic> call(String method, [Object params = const []]) =>
      _request(method, jsonEncode(params));

  Future<dynamic> _request(String method, String params) async {
    final client = HttpClient()..findProxy = (_) => 'DIRECT';
    Future<dynamic> send() async {
      final req = await client.postUrl(endpoint);
      req.followRedirects = false;
      req.headers.contentType = ContentType.json;
      req.write(
        '{"jsonrpc":"2.0","id":1,"method":${jsonEncode(method)},"params":$params}',
      );
      final res = await req.close();
      require(res.statusCode == 200, '$method failed (HTTP ${res.statusCode})');
      final raw = await res.transform(utf8.decoder).join();
      final envelope = jsonDecode(
        raw,
        reviver: (key, value) {
          // Reject any lossy integer conversion before a dump can be published.
          if (method == 'devnet_dump' && value is double) {
            throw StateError('Unsupported numeric precision in Devnet dump');
          }
          return value;
        },
      ) as Json;
      final error = envelope['error'];
      final code = error is Json && error['code'] is int
          ? error['code']
          : 'unknown';
      require(
        envelope['id'] == 1 && envelope.containsKey('result'),
        '$method failed (RPC $code)',
      );
      return envelope['result'];
    }

    try {
      return await send().timeout(const Duration(seconds: 15));
    } on FormatException {
      throw StateError('Malformed $method response');
    } finally {
      client.close(force: true);
    }
  }

  Future<List<Json>> accounts() async {
    final result = (await call('devnet_getPredeployedAccounts') as List)
        .cast<Json>();
    require(
      result.length == 2 && result.every((a) => a['private_key'] is String),
      'Expected two local signing accounts',
    );
    return result;
  }

  Future<Json> mined(String hash) async {
    final receipt = await call('starknet_getTransactionReceipt', {
      'transaction_hash': hash,
    }) as Json;
    require(
      receipt['block_hash'] != null &&
          receipt['execution_status'] == 'SUCCEEDED' &&
          receipt['finality_status'] == 'ACCEPTED_ON_L2',
      'Expected a successful mined transaction',
    );
    return {'hash': hex(hash), 'block': hex(receipt['block_hash'])};
  }

  Future<Json> mint(String address, BigInt amount) async {
    // The deploy-account prefund exceeds a signed 64-bit Dart int.
    final result = await _request(
      'devnet_mint',
      '{"address":${jsonEncode(address)},"amount":$amount,"unit":"FRI"}',
    );
    return mined(result['tx_hash']);
  }
}
