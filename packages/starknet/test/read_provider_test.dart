import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

void main() {
  test(
    'getStorageProof decodes proof nodes and rejects pre-confirmed blocks',
    () async {
      final provider = await _serve((request, body) async {
        expect(body['method'], 'starknet_getStorageProof');
        _reply(request, body, {
          'classes_proof': [
            {
              'node_hash': '0x1',
              'node': {'left': '0x2', 'right': '0x3'},
            },
            {
              'node_hash': '0x4',
              'node': {'path': '0x5', 'length': 3, 'child': '0x6'},
            },
          ],
          'contracts_proof': {'nodes': [], 'contract_leaves_data': []},
          'contracts_storage_proofs': [],
          'global_roots': {
            'contracts_tree_root': '0x7',
            'classes_tree_root': '0x8',
            'block_hash': '0x9',
          },
        });
      });
      final proof = await provider.getStorageProof(
        blockId: BlockId.latest,
        classHashes: [ClassHash.fromHex('0x10')],
      );
      expect(proof.classesProof.first.node, isA<MerkleNodeBinaryNode>());
      expect(proof.classesProof.last.node, isA<MerkleNodeEdgeNode>());
      expect(proof.globalRoots.blockHash, BlockHash.fromHex('0x9'));
      await expectLater(
        provider.getStorageProof(blockId: BlockId.preConfirmed),
        throwsA(_failure(FailureKind.invalidParameters)),
      );
    },
  );

  test('getMessagesStatus decodes a successful L1 message', () async {
    final provider = await _serve((request, body) async {
      expect(body['method'], 'starknet_getMessagesStatus');
      _reply(request, body, [
        {
          'transaction_hash': '0x21',
          'finality_status': 'ACCEPTED_ON_L2',
          'execution_status': 'SUCCEEDED',
        },
      ]);
    });
    final messages = await provider.getMessagesStatus(
      transactionHash: L1TransactionHash.fromHex('0x1'),
    );
    expect(messages.single.transactionHash, TransactionHash.fromHex('0x21'));
    expect(messages.single.executionResult, isA<ExecutionResultSucceeded>());
  });

  test('historical transaction and contract variants stay typed', () async {
    final provider = await _serve((request, body) async {
      final method = body['method'];
      final result = switch (method) {
        'starknet_getTransactionByHash' => {
          'type': 'L1_HANDLER',
          'version': '0x0',
          'nonce': '0x12',
          'transaction_hash': '0x21',
          'contract_address': '0x11',
          'entry_point_selector': '0x10',
          'calldata': ['0x3'],
        },
        'starknet_getClass' => {
          'program': 'AA==',
          'entry_points_by_type': {
            'CONSTRUCTOR': [],
            'EXTERNAL': [],
            'L1_HANDLER': [],
          },
        },
        _ => throw StateError(method.toString()),
      };
      _reply(request, body, result);
    });
    final tx = await provider.getTransactionByHash(
      transactionHash: TransactionHash.fromHex('0x21'),
    );
    expect(tx, isA<TransactionL1Handler>());
    expect((tx as TransactionL1Handler).value.calldata.single, Felt.fromInt(3));
    final legacy = await provider.getClass(
      blockId: BlockId.latest,
      classHash: ClassHash.fromHex('0x10'),
    );
    expect(legacy, isA<ContractClassLegacy>());
    expect((legacy as ContractClassLegacy).value.program, [0]);
  });

  test('Felt preserves the full field and rejects modular reduction', () {
    final largest = Felt.modulus - BigInt.one;
    final felt = Felt.fromBigInt(largest);
    expect(felt.bytes.length, 32);
    expect(felt.toBigInt(), largest);
    expect(Felt.fromHex(felt.toCanonicalHex()), felt);
    expect(Felt.fromHex('0x000a').hashCode, Felt.fromInt(10).hashCode);
    expect(() => felt.bytes[0] = 0, throwsUnsupportedError);
    expect(() => Felt.fromBigInt(Felt.modulus), throwsRangeError);
    expect(() => Felt.fromInt(-1), throwsRangeError);
    expect(() => Felt.fromHex('-0x1'), throwsFormatException);
    expect(() => Felt.fromHex('0x1\n'), throwsFormatException);
    expect(() => StorageKey.fromBigInt(BigInt.one << 251), throwsRangeError);
    expect(() => BlockNumber(BigInt.one << 64), throwsRangeError);
    expect(BlockId.number(42), NumberedBlockId(BlockNumber.fromInt(42)));
    expect(
      HashedBlockId(BlockHash.fromHex('0x1')),
      BlockId.hash(BlockHash.fromHex('1')),
    );
  });

  test(
    'typed reads, flags, headers, and pagination cross the native boundary',
    () async {
      final visited = <String>[];
      final provider = await _serve(
        (request, body) async {
          expect(request.headers.value('X-Test-Token'), 'fixture');
          expect(
            request.headers.value(HttpHeaders.userAgentHeader),
            'starknet-read-test',
          );
          final method = body['method'] as String;
          visited.add(method);
          final result = switch (method) {
            'starknet_specVersion' => '0.10.2',
            'starknet_chainId' => '0x534e5f5345504f4c4941',
            'starknet_blockNumber' => 128,
            'starknet_blockHashAndNumber' => {
              'block_hash': '0x101',
              'block_number': 128,
            },
            'starknet_syncing' => false,
            'starknet_getEvents' => _eventResult(body['params']),
            'starknet_getStorageAt' => _storageResult(body['params']),
            _ => throw StateError(method),
          };
          _reply(request, body, result);
        },
        options: (url) => RpcProviderOptions(
          url: url,
          allowLocalHttp: true,
          verifyRpcVersion: true,
          headers: {'X-Test-Token': 'fixture'},
          userAgent: 'starknet-read-test',
        ),
      );
      final (version, chain, number, block, sync) = await (
        provider.specVersion(),
        provider.chainId(),
        provider.blockNumber(),
        provider.blockHashAndNumber(),
        provider.syncing(),
      ).wait;
      expect(version.text, '0.10.2');
      expect(chain.toCanonicalHex(), '0x534e5f5345504f4c4941');
      expect(number, BigInt.from(128));
      expect(block.blockNumber, number);
      expect(block.blockHash, BlockHash.fromHex('0x101'));
      expect(sync, isA<SyncStatusTypeNotSyncing>());
      final filter = EventFilter(
        fromBlock: BlockId.number(128),
        keys: [
          [Felt.fromInt(3)],
        ],
      );
      final first = await provider.getEvents(filter: filter, chunkSize: 1);
      final next = await provider.getEvents(
        filter: filter,
        chunkSize: 1,
        continuationToken: first.continuationToken,
      );
      expect(first.continuationToken, 'opaque/+/=');
      expect(first.events.single.keys.single, Felt.fromInt(3));
      expect(next.continuationToken, isNull);
      expect(
        next.events.single.transactionHash,
        TransactionHash.fromHex('0x22'),
      );
      final value = await provider.getStorageAt(
        contractAddress: ContractAddress.fromHex('0x11'),
        key: StorageKey.fromHex('0x12'),
        blockId: BlockId.latest,
        includeLastUpdateBlock: true,
      );
      expect(value, isA<GetStorageAtResultValueWithMetadata>());
      expect(
        (value as GetStorageAtResultValueWithMetadata).value.lastUpdateBlock,
        number,
      );
      await Future.wait([provider.dispose(), provider.dispose()]);
      await expectLater(
        provider.blockNumber(),
        throwsA(_failure(FailureKind.closed)),
      );
      expect(
        visited.where((method) => method == 'starknet_specVersion').length,
        2,
      );
    },
  );

  test(
    'rate limiting retries, peer errors retain codes, and errors are redacted',
    () async {
      var attempts = 0;
      final provider = await _serve(
        (request, body) async {
          attempts++;
          if (attempts == 1) {
            request.response.statusCode = 429;
            request.response.headers.set(HttpHeaders.retryAfterHeader, '0');
          } else {
            request.response.write(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': body['id'],
                'error': {
                  'code': -9223372036854775807,
                  'message': 'do not expose credentials',
                  'data': {'secret': 'fixture'},
                },
              }),
            );
          }
        },
        options: (url) =>
            RpcProviderOptions(url: url, allowLocalHttp: true, maxAttempts: 3),
      );
      try {
        await provider.blockNumber();
        fail('expected an RPC error');
      } on StarknetException catch (error) {
        expect(error.kind, FailureKind.rpc);
        expect(error.rpcCode, -9223372036854775807);
        expect(error.toString(), isNot(contains('credentials')));
      }
      expect(attempts, 2);
    },
  );

  test('a request deadline includes retry waits', () async {
    var attempts = 0;
    final provider = await _serve(
      (request, _) async {
        attempts++;
        request.response.statusCode = 503;
        request.response.headers.set(HttpHeaders.retryAfterHeader, '10');
      },
      options: (url) => RpcProviderOptions(
        url: url,
        allowLocalHttp: true,
        maxAttempts: 3,
        requestTimeout: const Duration(milliseconds: 300),
        connectTimeout: const Duration(milliseconds: 200),
      ),
    );
    await expectLater(
      provider.blockNumber(),
      throwsA(_failure(FailureKind.deadline)),
    );
    expect(attempts, 1);
  });

  test(
    'a large typed result is delivered in one call and respects the limit',
    () async {
      final large = List.filled(
        45000,
        '0x${(Felt.modulus - BigInt.one).toRadixString(16)}',
      );
      final provider = await _serve((request, body) async {
        expect(body['method'], 'starknet_call');
        _reply(request, body, large);
      });
      final block = BlockId.latest;
      final call = FunctionCall(
        contractAddress: ContractAddress.fromHex('0x11'),
        entryPointSelector: EntryPointSelector.fromHex('0x12'),
      );
      final values = await provider.call(request: call, blockId: block);
      expect(values.length, large.length);
      expect(values.last.toBigInt(), Felt.modulus - BigInt.one);
      expect(() => values.clear(), throwsUnsupportedError);
      final bounded = await _serve(
        (request, body) async => _reply(request, body, large),
        options: (url) => RpcProviderOptions(
          url: url,
          allowLocalHttp: true,
          maxResponseBytes: 1024,
        ),
      );
      await expectLater(
        bounded.call(request: call, blockId: block),
        throwsA(_failure(FailureKind.protocol)),
      );
    },
  );
  test('disposal cancels an active HTTP read and remains idempotent', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final provider = await _serve((request, body) async {
      started.complete();
      await release.future;
      _reply(request, body, 7);
    });
    final pending = expectLater(
      provider.blockNumber(),
      throwsA(_failure(FailureKind.closed)),
    );
    try {
      await started.future.timeout(const Duration(seconds: 5));
      await Future.wait([provider.dispose(), provider.dispose()]);
      await pending;
    } finally {
      release.complete();
    }
  });
}

Matcher _failure(FailureKind kind) =>
    isA<StarknetException>().having((error) => error.kind, 'kind', kind);

Object _eventResult(Object? params) {
  final list = params is List ? params : [if (params is Map) params['filter']];
  final query = list.single as Map;
  expect(query['from_block'], {'block_number': 128});
  expect(query['keys'], [
    ['0x3'],
  ]);
  expect(query['chunk_size'], 1);
  final token = query['continuation_token'];
  if (token != null) expect(token, 'opaque/+/=');
  return {
    if (token == null) 'continuation_token': 'opaque/+/=',
    'events': [
      {
        'from_address': '0x11',
        'keys': ['0x3'],
        'data': ['0x4'],
        'block_hash': '0x101',
        'block_number': 128,
        'transaction_hash': token == null ? '0x21' : '0x22',
        'transaction_index': 0,
        'event_index': 0,
      },
    ],
  };
}

Object _storageResult(Object? params) {
  expect(jsonEncode(params), contains('INCLUDE_LAST_UPDATE_BLOCK'));
  return {'value': '0x123', 'last_update_block': 128};
}

void _reply(HttpRequest request, Map<String, dynamic> body, Object result) {
  request.response.headers.contentType = ContentType.json;
  request.response.write(
    jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': result}),
  );
}

Future<RpcProvider> _serve(
  Future<void> Function(HttpRequest, Map<String, dynamic>) reply, {
  RpcProviderOptions Function(Uri)? options,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    try {
      expect(request.method, 'POST');
      final body = jsonDecode(
        await utf8.decoder.bind(request).join(),
      ) as Map<String, dynamic>;
      expect(body['jsonrpc'], '2.0');
      await reply(request, body);
    } finally {
      await request.response.close();
    }
  });
  final url = Uri.parse('http://127.0.0.1:${server.port}/rpc');
  final provider = await RpcProvider.open(
    options?.call(url) ?? RpcProviderOptions(url: url, allowLocalHttp: true),
  );
  addTearDown(provider.dispose);
  return provider;
}
