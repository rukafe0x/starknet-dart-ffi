part of '../starknet.dart';

enum TypedDataRevision { legacy, active }

final class TypedDataField {
  final String name;
  final String type;
  final String? contains;
  const TypedDataField(this.name, this.type, {this.contains});
  Map<String, String> _toJson() => {
    'name': name,
    'type': type,
    'contains': ?contains,
  };
}

final class TypedDataDomain {
  final String name;
  final String version;
  final ChainId chainId;
  final TypedDataRevision revision;
  const TypedDataDomain({
    required this.name,
    required this.version,
    required this.chainId,
    this.revision = TypedDataRevision.active,
  });
}

/// SNIP-12 data. Large JSON integers should be supplied as strings.
final class TypedData {
  final String _json;
  final TypedDataDomain domain;
  TypedData._(this._json, this.domain);

  static Future<TypedData> fromJson(String json) async {
    await StarknetSdk.initialize();
    final validated = await _call(
      'typedData',
      () => native.typedDataOperation(json: json, operation: 'validate'),
    );
    final result = jsonDecode(validated) as Map<String, dynamic>;
    final domain = result['domain'] as Map<String, dynamic>;
    return TypedData._(
      json,
      TypedDataDomain(
        name: domain['name'].toString(),
        version: domain['version'].toString(),
        chainId: ChainId._(Felt.fromHex(result['chainId'] as String).bytes),
        revision: result['revision'] == '0'
            ? TypedDataRevision.legacy
            : TypedDataRevision.active,
      ),
    );
  }

  static Future<TypedData> create({
    required TypedDataDomain domain,
    required Map<String, List<TypedDataField>> types,
    required String primaryType,
    required Map<String, Object?> message,
  }) {
    final active = domain.revision == TypedDataRevision.active;
    final domainType = active ? 'StarknetDomain' : 'StarkNetDomain';
    if (types.containsKey(domainType)) {
      throw ArgumentError('Domain type is supplied by the SDK');
    }
    return fromJson(
      jsonEncode({
        'types': {
          for (final entry in types.entries)
            entry.key: entry.value.map((f) => f._toJson()).toList(),
          domainType: [
            for (final name in [
              'name',
              'version',
              'chainId',
              if (active) 'revision',
            ])
              {'name': name, 'type': active ? 'shortstring' : 'felt'},
          ],
        },
        'primaryType': primaryType,
        'domain': {
          'name': domain.name,
          'version': domain.version,
          'chainId': domain.chainId.toCanonicalHex(),
          if (active) 'revision': 1,
        },
        'message': message,
      }),
    );
  }

  Future<Felt> _hash(
    String operation, {
    String? type,
    ContractAddress? address,
  }) async => Felt.fromHex(
    await _call(
      'typedData',
      () => native.typedDataOperation(
        json: _json,
        operation: operation,
        typeName: type,
        address: address?.bytes,
      ),
    ),
  );
  Future<Felt> typeHash(String name) => _hash('type', type: name);
  Future<Felt> domainHash() => _hash('domain');
  Future<Felt> structHash() => _hash('struct');
  Future<Felt> messageHash(ContractAddress account) =>
      _hash('message', address: account);
  String toJson() => _json;
}

final class TypedDataSigningRequest {
  final TypedData data;
  final ContractAddress account;
  final Felt digest;
  const TypedDataSigningRequest._(this.data, this.account, this.digest);
}

abstract interface class TypedDataSigner implements Signer {
  Future<Signature> signTypedData(TypedDataSigningRequest request);
}

abstract interface class TypedDataAccountProfile implements AccountProfile {
  Calldata encodeTypedDataSignature(Signature signature);
  Future<bool> verifyTypedDataLocally(
    PublicKey key,
    Felt digest,
    Signature signature,
  );
  Future<bool> verifyTypedDataOnChain(
    Account account,
    Felt digest,
    Signature signature,
  );
}

abstract interface class OutsideExecutionAccountProfile
    implements TypedDataAccountProfile {}

extension AccountTypedData on Account {
  void _checkTypedChain(TypedData data) {
    if (data.domain.chainId != chainId) {
      throw const StarknetException(
        FailureKind.configuration,
        'typedDataChain',
      );
    }
  }

  Future<Signature> signTypedData(TypedData data) =>
      _run(() => _signTypedData(data));

  Future<Signature> _signTypedData(TypedData data) async {
    _checkTypedChain(data);
    if (_deployment != null) {
      throw StateError('Connect to the deployed account first');
    }
    final current = signer;
    if (current is! TypedDataSigner || profile is! TypedDataAccountProfile) {
      throw UnsupportedError(
        'Typed-data signing is unavailable for this account',
      );
    }
    final epoch = engine._signerEpochs[_id] ?? 0;
    await _verifyClass();
    await profile.verifySigner(this);
    final digest = await data.messageHash(address);
    final signature = await current.signTypedData(
      TypedDataSigningRequest._(data, address, digest),
    );
    if (!identical(current, signer) ||
        epoch != (engine._signerEpochs[_id] ?? 0)) {
      throw const StarknetException(
        FailureKind.configuration,
        'typedDataSignerChanged',
      );
    }
    return signature;
  }

  Future<bool> verifyTypedData(
    TypedData data,
    Signature signature, {
    bool onChain = true,
  }) => _run(() async {
    _checkTypedChain(data);
    final rules = profile;
    if (rules is! TypedDataAccountProfile) {
      throw UnsupportedError('Typed-data verification is unavailable');
    }
    final digest = await data.messageHash(address);
    if (onChain) return rules.verifyTypedDataOnChain(this, digest, signature);
    if (!signer.capabilities.canVerifyLocally) {
      throw UnsupportedError('Local verification is unavailable');
    }
    return rules.verifyTypedDataLocally(
      await signer.publicKey(),
      digest,
      signature,
    );
  });
}

final class OutsideExecution {
  static final anyCaller = ContractAddress.fromHex('0x414e595f43414c4c4552');
  final ContractAddress caller;
  final Felt nonce;
  final BigInt executeAfter;
  final BigInt executeBefore;
  final List<FunctionCall> calls;
  OutsideExecution({
    required this.caller,
    required this.nonce,
    required this.executeAfter,
    required this.executeBefore,
    required Iterable<FunctionCall> calls,
  }) : calls = List.unmodifiable(calls) {
    _checkedUnsigned(executeAfter, 64, 'executeAfter');
    _checkedUnsigned(executeBefore, 64, 'executeBefore');
    if (executeAfter >= executeBefore || this.calls.isEmpty) {
      throw ArgumentError(
        'A nonempty call list and an increasing time window are required',
      );
    }
  }

  Future<TypedData> typedData(ChainId chainId) async {
    await StarknetSdk.initialize();
    return TypedData.fromJson(
      await _call(
        'outsideExecution',
        () => native.outsideTypedData(
          request: jsonEncode({
            'caller': caller.toCanonicalHex(),
            'nonce': nonce.toCanonicalHex(),
            'executeAfter': executeAfter.toString(),
            'executeBefore': executeBefore.toString(),
            'chainId': chainId.toCanonicalHex(),
            'calls': [
              for (final call in calls)
                {
                  'To': call.contractAddress.toCanonicalHex(),
                  'Selector': call.entryPointSelector.toCanonicalHex(),
                  'Calldata': call.calldata.values
                      .map((f) => f.toCanonicalHex())
                      .toList(),
                },
            ],
          }),
        ),
      ),
    );
  }
}

final class SignedOutsideExecution {
  final OutsideExecution request;
  final ContractAddress account;
  final ChainId chainId;
  final Signature signature;
  final FunctionCall _call;
  SignedOutsideExecution._(
    this.request,
    this.account,
    this.chainId,
    this.signature,
    this._call,
  );
  Future<FunctionCall> prepareCall() async => _call;
}

extension AccountOutsideExecution on Account {
  Future<Contract> _outsideContract() async {
    if (profile is! OutsideExecutionAccountProfile) {
      throw UnsupportedError('SNIP-9 v2 is unavailable for this profile');
    }
    await _verifyClass();
    // The pinned Devnet genesis class embeds SRC9 v2 but its initial
    // SRC5 storage does not advertise it. Require the verified class
    // and the actual deployed ABI, then check nonce availability on-chain.
    final contract = await Contract.fromAddress(
      address: address,
      provider: provider,
    );
    await contract.prepareCall(
      'execute_from_outside_v2',
      arguments: [
        {
          'caller': address,
          'nonce': Felt.fromInt(0),
          'execute_after': BigInt.zero,
          'execute_before': BigInt.one,
          'calls': const <Object?>[],
        },
        const <Object?>[],
      ],
    );
    return contract;
  }

  Future<bool> isOutsideExecutionNonceValid(Felt nonce) => _run(() async {
    final contract = await _outsideContract();
    return (await contract.call(
          'is_valid_outside_execution_nonce',
          arguments: [nonce],
        )).single
        as bool;
  });

  Future<SignedOutsideExecution> signOutsideExecution(
    OutsideExecution request,
  ) => _run(() async {
    final contract = await _outsideContract();
    final available = await contract.call(
      'is_valid_outside_execution_nonce',
      arguments: [request.nonce],
    );
    if (available.single != true) {
      throw StateError('Outside execution nonce is already consumed');
    }
    final signature = await _signTypedData(await request.typedData(chainId));
    final fields = (profile as OutsideExecutionAccountProfile)
        .encodeTypedDataSignature(signature);
    final call = await contract.prepareCall(
      'execute_from_outside_v2',
      arguments: [
        {
          'caller': request.caller,
          'nonce': request.nonce,
          'execute_after': request.executeAfter,
          'execute_before': request.executeBefore,
          'calls': [
            for (final call in request.calls)
              {
                'to': call.contractAddress,
                'selector': call.entryPointSelector,
                'calldata': call.calldata.values,
              },
          ],
        },
        fields.values,
      ],
    );
    return SignedOutsideExecution._(request, address, chainId, signature, call);
  });
}
