import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:starknet/starknet.dart';

void main() => runApp(const MaterialApp(home: ReadOnlyScreen()));

class ReadOnlyScreen extends StatefulWidget {
  const ReadOnlyScreen({super.key});

  @override
  State<ReadOnlyScreen> createState() => _ReadOnlyScreenState();
}

class _ReadOnlyScreenState extends State<ReadOnlyScreen> {
  final _endpoint = TextEditingController(
    text: const String.fromEnvironment(
      'STARKNET_HTTP',
      defaultValue: 'http://10.0.2.2:5050/rpc',
    ),
  );
  final _transaction = TextEditingController();
  final _address = TextEditingController();
  final _selector = TextEditingController();
  final _calldata = TextEditingController();

  RpcProvider? _provider;
  bool _busy = false;
  String _result = '';

  Future<void> _run(Future<String> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _result = '';
    });
    try {
      final result = await operation();
      if (mounted) setState(() => _result = result);
    } on StarknetException catch (error) {
      if (mounted) setState(() => _result = error.toString());
    } on ParallelWaitError catch (error) {
      if (mounted) setState(() => _result = error.toString());
    } on FormatException {
      if (mounted)
        setState(() => _result = 'Check the endpoint or hexadecimal input.');
    } on RangeError {
      if (mounted)
        setState(
          () => _result = 'A hexadecimal input is outside its allowed range.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String> _connect() async {
    final provider = await RpcProvider.open(
      RpcProviderOptions(
        url: Uri.parse(_endpoint.text.trim()),
        allowLocalHttp: true,
        verifyRpcVersion: true,
      ),
    );
    if (!mounted) {
      await provider.dispose();
      return '';
    }
    _provider = provider;
    return _node();
  }

  Future<String> _node() async {
    final provider = _provider!;
    final (version, chain, latest) = await (
      provider.specVersion(),
      provider.chainId(),
      provider.blockHashAndNumber(),
    ).wait;
    final id = BlockId.hash(latest.blockHash);
    final block = await provider.getBlockWithTxHashes(blockId: id);
    final count = switch (block) {
      MaybePreConfirmedBlockWithTxHashesBlock(:final value) =>
        value.transactions.length,
      MaybePreConfirmedBlockWithTxHashesPreConfirmedBlock(:final value) =>
        value.transactions.length,
    };
    return 'RPC $version\nChain $chain\nBlock ${latest.blockNumber} · $count transactions\n${latest.blockHash}';
  }

  Future<String> _lookup() async {
    final hash = TransactionHash.fromHex(_transaction.text.trim());
    final provider = _provider!;
    final (transaction, receipt) = await (
      provider.getTransactionByHash(transactionHash: hash),
      provider.getTransactionReceipt(transactionHash: hash),
    ).wait;
    return '${transaction.runtimeType}\n${receipt.receipt.runtimeType}\n$hash';
  }

  Future<String> _callContract() async {
    final data = _calldata.text.trim();
    final result = await _provider!.call(
      request: FunctionCall(
        contractAddress: ContractAddress.fromHex(_address.text.trim()),
        entryPointSelector: EntryPointSelector.fromHex(_selector.text.trim()),
        calldata: data.isEmpty
            ? const []
            : data.split(',').map((word) => Felt.fromHex(word.trim())),
      ),
      blockId: BlockId.latest,
    );
    return result.isEmpty
        ? 'No return values'
        : result.map((item) => item.toCanonicalHex()).join('\n');
  }

  Future<String> _close() async {
    final provider = _provider;
    _provider = null;
    await provider?.dispose();
    return 'Disconnected';
  }

  @override
  void dispose() {
    unawaited(_provider?.dispose().catchError((Object _) {}));
    for (final input in [
      _endpoint,
      _transaction,
      _address,
      _selector,
      _calldata,
    ]) {
      input.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connected = _provider != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Starknet RPC')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _endpoint,
              enabled: !connected && !_busy,
              decoration: const InputDecoration(labelText: 'RPC endpoint'),
            ),
            Wrap(
              spacing: 12,
              children: [
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(connected ? _node : _connect),
                  child: Text(connected ? 'Read latest block' : 'Connect'),
                ),
                if (connected)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _run(_close),
                    child: const Text('Disconnect'),
                  ),
              ],
            ),
            if (connected) ...[
              TextField(
                controller: _transaction,
                decoration: const InputDecoration(
                  labelText: 'Transaction hash',
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _run(_lookup),
                  child: const Text('Look up transaction'),
                ),
              ),
              TextField(
                controller: _address,
                decoration: const InputDecoration(
                  labelText: 'Contract address',
                ),
              ),
              TextField(
                controller: _selector,
                decoration: const InputDecoration(
                  labelText: 'Entry point selector',
                ),
              ),
              TextField(
                controller: _calldata,
                decoration: const InputDecoration(
                  labelText: 'Calldata (comma-separated hex)',
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _run(_callContract),
                  child: const Text('Read contract'),
                ),
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_result.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SelectableText(_result),
              ),
          ],
        ),
      ),
    );
  }
}
