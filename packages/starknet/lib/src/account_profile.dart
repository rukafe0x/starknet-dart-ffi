part of '../starknet.dart';

enum AccountOperation { invoke, declare, deployAccount }

/// Immutable contract-specific rules. Signers retain their own key formats.
abstract interface class AccountProfile {
  ClassHash get classHash;
  Set<AccountOperation> get supportedOperations;
  bool requiresQuerySignature(AccountOperation operation);
  Future<Calldata> constructorCalldata(PublicKey publicKey);
  Future<Calldata> encodeCalls(List<FunctionCall> calls);
  TransactionSignature encodeSignature(
    SigningRequest request,
    Signature signature,
  );
  Future<void> verifySigner(Account account);
}
