part of '../starknet.dart';

final class ERC20 {
  final Contract contract;
  const ERC20(this.contract);
  static Future<ERC20> fromAddress({
    required ContractAddress address,
    required RpcProvider provider,
    Account? account,
  }) async => ERC20(
    await Contract.fromAddress(
      address: address,
      provider: provider,
      account: account,
    ),
  );
  Future<String> name() async =>
      utf8.decode((await contract.call('name')).single as Uint8List);
  Future<String> symbol() async =>
      utf8.decode((await contract.call('symbol')).single as Uint8List);
  Future<int> decimals() async =>
      (await contract.call('decimals')).single as int;
  Future<Uint256> totalSupply() async =>
      (await contract.call('total_supply')).single as Uint256;
  Future<Uint256> balanceOf(ContractAddress owner) async =>
      (await contract.call('balance_of', arguments: [owner])).single as Uint256;
  Future<Uint256> allowance(
    ContractAddress owner,
    ContractAddress spender,
  ) async =>
      (await contract.call('allowance', arguments: [owner, spender])).single
          as Uint256;
  Future<FunctionCall> prepareApprove(
    ContractAddress spender,
    Uint256 amount,
  ) => contract.prepareCall('approve', arguments: [spender, amount]);
  Future<SubmittedTransaction> approve(
    ContractAddress spender,
    Uint256 amount, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'approve',
    arguments: [spender, amount],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
  Future<FunctionCall> prepareTransfer(
    ContractAddress recipient,
    Uint256 amount,
  ) => contract.prepareCall('transfer', arguments: [recipient, amount]);
  Future<SubmittedTransaction> transfer(
    ContractAddress recipient,
    Uint256 amount, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'transfer',
    arguments: [recipient, amount],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
  Future<FunctionCall> prepareTransferFrom(
    ContractAddress owner,
    ContractAddress recipient,
    Uint256 amount,
  ) => contract.prepareCall(
    'transfer_from',
    arguments: [owner, recipient, amount],
  );
  Future<SubmittedTransaction> transferFrom(
    ContractAddress owner,
    ContractAddress recipient,
    Uint256 amount, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'transfer_from',
    arguments: [owner, recipient, amount],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
}

final class ERC721 {
  final Contract contract;
  const ERC721(this.contract);
  static Future<ERC721> fromAddress({
    required ContractAddress address,
    required RpcProvider provider,
    Account? account,
  }) async => ERC721(
    await Contract.fromAddress(
      address: address,
      provider: provider,
      account: account,
    ),
  );
  Future<String> name() async =>
      utf8.decode((await contract.call('name')).single as Uint8List);
  Future<String> symbol() async =>
      utf8.decode((await contract.call('symbol')).single as Uint8List);
  Future<Uint256> balanceOf(ContractAddress owner) async =>
      (await contract.call('balance_of', arguments: [owner])).single as Uint256;
  Future<ContractAddress> ownerOf(Uint256 tokenId) async =>
      (await contract.call('owner_of', arguments: [tokenId])).single
          as ContractAddress;
  Future<ContractAddress> getApproved(Uint256 tokenId) async =>
      (await contract.call('get_approved', arguments: [tokenId])).single
          as ContractAddress;
  Future<bool> isApprovedForAll(
    ContractAddress owner,
    ContractAddress operator,
  ) async =>
      (await contract.call(
            'is_approved_for_all',
            arguments: [owner, operator],
          )).single
          as bool;
  Future<FunctionCall> prepareApprove(ContractAddress to, Uint256 tokenId) =>
      contract.prepareCall('approve', arguments: [to, tokenId]);
  Future<SubmittedTransaction> approve(
    ContractAddress to,
    Uint256 tokenId, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'approve',
    arguments: [to, tokenId],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
  Future<FunctionCall> prepareSetApprovalForAll(
    ContractAddress operator,
    bool approved,
  ) => contract.prepareCall(
    'set_approval_for_all',
    arguments: [operator, approved],
  );
  Future<SubmittedTransaction> setApprovalForAll(
    ContractAddress operator,
    bool approved, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'set_approval_for_all',
    arguments: [operator, approved],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
  Future<FunctionCall> prepareTransferFrom(
    ContractAddress from,
    ContractAddress to,
    Uint256 tokenId,
  ) => contract.prepareCall('transfer_from', arguments: [from, to, tokenId]);
  Future<SubmittedTransaction> transferFrom(
    ContractAddress from,
    ContractAddress to,
    Uint256 tokenId, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'transfer_from',
    arguments: [from, to, tokenId],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
  Future<FunctionCall> prepareSafeTransferFrom(
    ContractAddress from,
    ContractAddress to,
    Uint256 tokenId, {
    List<Felt> data = const [],
  }) => contract.prepareCall(
    'safe_transfer_from',
    arguments: [from, to, tokenId, data],
  );
  Future<SubmittedTransaction> safeTransferFrom(
    ContractAddress from,
    ContractAddress to,
    Uint256 tokenId, {
    List<Felt> data = const [],
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => contract.invoke(
    'safe_transfer_from',
    arguments: [from, to, tokenId, data],
    options: options,
    v3Options: v3Options,
    cancellation: cancellation,
  );
}
