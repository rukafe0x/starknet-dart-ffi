import 'dart:convert';

import 'devnet_config.dart';
import 'devnet_manager.dart';
import 'devnet_rpc.dart';
import 'snapshot_manager.dart';

Json wireClass(Json artifact) => {
  for (final field in [
    'contract_class_version',
    'sierra_program',
    'entry_points_by_type',
  ])
    field: artifact[field],
  'abi': jsonEncode(artifact['abi']),
};

Future<Json> loadSignedVectors(DevnetManager node) async {
  final v = readJson('$fixtures/write/transaction_vectors.json');
  require(
    v['stateSha256'] == node.contracts['stateSha256'] &&
        v['devnet'] == version &&
        v['rpcVersion'] == rpcVersion,
    'Fixture version or dump checksum mismatch',
  );
  require(
    hex(await node.rpc.call('starknet_chainId')) == v['chainId'],
    'Fixture chain mismatch',
  );
  // Contributors and agents: signatures bind the nonce and all transaction
  // fields. Restore the pinned dump first. Verify any intentional changes
  // with an independent implementation before updating the vectors.
  for (final name in ['invoke', 'declare']) {
    final tx = v[name]['valid'];
    final observed = hex(
      await node.rpc.call('starknet_getNonce', {
        'block_id': 'latest',
        'contract_address': tx['sender_address'],
      }),
    );
    require(observed == hex(tx['nonce']), 'Unexpected $name starting nonce');
  }
  final invoke = v['invoke']['valid'];
  require(
    node.contracts['owner'] == hex(invoke['sender_address']) &&
        v['counter']['address'] ==
            node.contracts['contracts']['counter']['address'],
    'Fixture address mismatch',
  );
  final contract = wireClass(readJson(verifiedSierra()));
  for (final kind in ['valid', 'invalid']) {
    v['declare'][kind]['contract_class'] = contract;
  }
  return {
    ...v,
    'owner': invoke['sender_address'],
    'initialNonce': invoke['nonce'],
  };
}
