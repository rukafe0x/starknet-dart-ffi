@Tags(['integration'])
library;

import 'package:test/test.dart';

import '../../bin/examples/erc20.dart' as erc20;
import '../../bin/examples/erc721.dart' as erc721;

void main() {
  test('MyToken through the ERC20 wrapper', erc20.main);
  test('Phase6Nft through the ERC721 wrapper', erc721.main);
}
