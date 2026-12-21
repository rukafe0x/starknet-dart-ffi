import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final owner = await demo.account(0);
  final spender = await demo.account(1);
  final address = demo.address('myToken');
  final token = await ERC20.fromAddress(
    address: address,
    provider: demo.provider,
    account: owner,
  );
  final delegated = ERC20(
    await Contract.fromAddress(
      address: address,
      provider: demo.provider,
      account: spender,
    ),
  );
  Uint256 amount(int value) => Uint256.fromBigInt(BigInt.from(value));
  final initial = (await token.balanceOf(spender.address)).toBigInt();
  check(await token.name() == 'MyToken', 'Token name is MyToken');
  check(await token.symbol() == 'MTK', 'Token symbol is MTK');
  check(await token.decimals() == 18, 'Decimals: 18');
  final supply = (await token.totalSupply()).toBigInt();
  check(supply == BigInt.from(10).pow(27), 'Total supply: $supply');
  print('Initial recipient balance: $initial');

  final receipt = await showReceipt(
    await token.transfer(spender.address, amount(7)),
  );
  final events = (receipt.receipt as TransactionReceiptInvoke).value.events;
  for (final event in await token.contract.decodeEvents(events)) {
    print('Token event: ${event.name}');
  }
  await showReceipt(await token.approve(spender.address, amount(10)));
  check(
    (await token.allowance(owner.address, spender.address)).toBigInt() ==
        BigInt.from(10),
    'Allowance is 10',
  );
  await showReceipt(
    await delegated.transferFrom(owner.address, spender.address, amount(3)),
  );

  final approve = await token.prepareApprove(spender.address, amount(9));
  final transfer = await token.prepareTransfer(spender.address, amount(1));
  final transferFrom = await delegated.prepareTransferFrom(
    owner.address,
    spender.address,
    amount(2),
  );
  showCall('approve', approve);
  showCall('transfer', transfer);
  showCall('transfer_from', transferFrom);
  await showReceipt(await owner.execute([approve, transfer]));
  await showReceipt(await spender.execute([transferFrom]));
  check(
    (await token.balanceOf(spender.address)).toBigInt() ==
        initial + BigInt.from(13),
    'Recipient balance increased by 13',
  );
  check(
    (await token.allowance(owner.address, spender.address)).toBigInt() ==
        BigInt.from(7),
    'Final allowance is 7',
  );
});
