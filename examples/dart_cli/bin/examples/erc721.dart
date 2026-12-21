import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final owner = await demo.account(0);
  final operator = await demo.account(1);
  final artifact = await demo.nftArtifact();
  await showReceipt(
    await owner.declare(
      contractClass: artifact.contractClass,
      compiledClassHash: artifact.compiledClassHash,
    ),
  );
  final deployment = await owner.deployContract(
    artifact: artifact,
    constructorArgs: [owner.address],
    salt: Felt.fromInt(606),
  );
  final nft = ERC721(await deployment.waitForContract());
  final delegated = await ERC721.fromAddress(
    address: deployment.address,
    provider: demo.provider,
    account: operator,
  );
  final id = Uint256.fromBigInt(BigInt.one);
  check(await nft.name() == 'Phase Six NFT', 'NFT name is Phase Six NFT');
  check(await nft.symbol() == 'PH6', 'NFT symbol is PH6');
  check(
    (await nft.balanceOf(owner.address)).toBigInt() == BigInt.one,
    'Owner balance is 1',
  );
  check(await nft.ownerOf(id) == owner.address, 'Token 1 belongs to the owner');

  await showReceipt(await nft.approve(operator.address, id));
  check(
    await nft.getApproved(id) == operator.address,
    'Token approval matches the operator',
  );
  await showReceipt(await nft.setApprovalForAll(operator.address, true));
  check(
    await nft.isApprovedForAll(owner.address, operator.address),
    'Operator approval granted',
  );
  final approval = await nft.prepareApprove(operator.address, id);
  final operatorApproval = await nft.prepareSetApprovalForAll(
    operator.address,
    true,
  );
  final transfer = await delegated.prepareTransferFrom(
    owner.address,
    operator.address,
    id,
  );
  final safeTransfer = await delegated.prepareSafeTransferFrom(
    operator.address,
    owner.address,
    id,
  );
  showCall('approve', approval);
  showCall('set_approval_for_all', operatorApproval);
  showCall('transfer_from', transfer);
  showCall('safe_transfer_from', safeTransfer);
  await showReceipt(await owner.execute([approval, operatorApproval]));
  await showReceipt(await operator.execute([transfer]));
  check(
    await nft.ownerOf(id) == operator.address,
    'Prepared transfer moved token 1',
  );
  await showReceipt(
    await delegated.safeTransferFrom(operator.address, owner.address, id),
  );
  check(
    await nft.ownerOf(id) == owner.address,
    'Safe transfer returned token 1',
  );
  await showReceipt(
    await delegated.transferFrom(owner.address, operator.address, id),
  );
  await showReceipt(await operator.execute([safeTransfer]));
  check(
    await nft.ownerOf(id) == owner.address,
    'Prepared safe transfer returned token 1',
  );
  await showReceipt(await nft.setApprovalForAll(operator.address, false));
  check(
    !await nft.isApprovedForAll(owner.address, operator.address),
    'Operator approval revoked',
  );
});
