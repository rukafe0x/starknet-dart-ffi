import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final account = await demo.account(0);
  Future<TypedData> make(int value, TypedDataRevision revision) =>
      TypedData.create(
        domain: TypedDataDomain(
          name: 'Demo',
          version: '1',
          chainId: account.chainId,
          revision: revision,
        ),
        types: const {
          'Note': [TypedDataField('value', 'felt')],
        },
        primaryType: 'Note',
        message: {'value': value.toString()},
      );
  for (final revision in TypedDataRevision.values) {
    final data = await TypedData.fromJson((await make(42, revision)).toJson());
    print('Revision: ${data.domain.revision.name}');
    print('Type hash: ${await data.typeHash('Note')}');
    print('Domain hash: ${await data.domainHash()}');
    print('Struct hash: ${await data.structHash()}');
    print('Message hash: ${await data.messageHash(account.address)}');
    final signature = await account.signTypedData(data);
    print('Signature bytes: ${signature.bytes.length}');
    check(
      await account.verifyTypedData(data, signature, onChain: false),
      'Local verification passed',
    );
    check(
      await account.verifyTypedData(data, signature),
      'On-chain verification passed',
    );
    check(
      !await account.verifyTypedData(
        await make(43, revision),
        signature,
        onChain: false,
      ),
      'Modified message rejected',
    );
  }
});
