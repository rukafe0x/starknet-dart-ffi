import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:starknet/starknet.dart' as sn;

void main() => runApp(const MaterialApp(home: NodeScreen()));

class NodeScreen extends StatefulWidget {
  const NodeScreen({super.key});
  @override
  State<NodeScreen> createState() => _NodeScreenState();
}

class _NodeScreenState extends State<NodeScreen> with WidgetsBindingObserver {
  final http = TextEditingController(
    text: const String.fromEnvironment(
      'STARKNET_HTTP',
      defaultValue: 'http://10.0.2.2:5050/rpc',
    ),
  );
  final ws = TextEditingController(
    text: const String.fromEnvironment(
      'STARKNET_WS',
      defaultValue: 'ws://10.0.2.2:5050/ws',
    ),
  );
  sn.StarknetClient? client;
  StreamSubscription<sn.BlockHeader>? heads;
  String result = '';
  bool busy = false;
  bool resumeHeads = false;
  Future<void> lifecycle = Future.value();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void show(String value) {
    if (mounted) setState(() => result = value);
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      show(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> connect() async {
    final opened = await sn.StarknetClient.open(
      sn.ProviderOptions(
        httpUrl: Uri.parse(http.text),
        webSocketUrl: Uri.parse(ws.text),
        allowLocalDevnet: true,
      ),
    );
    if (!mounted) {
      await opened.close();
      return;
    }
    client = opened;
    await read();
  }

  Future<void> read() async {
    final c = client;
    if (c == null) return;
    final (ver, chain, block) = await (
      c.specVersion(),
      c.chainId(),
      c.blockNumber(),
    ).wait;
    show('RPC $ver\nChain $chain\nBlock $block');
  }

  void subscribe() {
    final c = client;
    if (c == null || heads != null) return;
    heads = c.newHeads().listen(
      (h) => show('Block ${h.number}\n${h.hash}'),
      onError: (Object e) => show(e.toString()),
      onDone: () {
        if (mounted) setState(() => heads = null);
      },
    );
    show('Waiting for a header');
  }

  Future<void> stop() async {
    final sub = heads;
    heads = null;
    await sub?.cancel();
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    lifecycle = lifecycle
        .then((_) async {
          if (!mounted) return;
          if (state == AppLifecycleState.paused) {
            resumeHeads = heads != null;
            await stop();
            await client?.disconnectWebSocket();
          } else if (state == AppLifecycleState.resumed && client != null) {
            await read();
            if (mounted && resumeHeads) {
              resumeHeads = false;
              subscribe();
            }
          }
        })
        .catchError((Object e) => show(e.toString()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(client?.close().catchError((Object _) {}));
    http.dispose();
    ws.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Starknet node')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: http,
            enabled: client == null,
            decoration: const InputDecoration(labelText: 'HTTP endpoint'),
          ),
          TextField(
            controller: ws,
            enabled: client == null,
            decoration: const InputDecoration(labelText: 'WebSocket endpoint'),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            children: [
              FilledButton(
                onPressed: busy
                    ? null
                    : () => perform(client == null ? connect : read),
                child: Text(client == null ? 'Connect' : 'Read node'),
              ),
              OutlinedButton(
                onPressed: busy || client == null
                    ? null
                    : () => perform(() async {
                        if (heads == null) {
                          subscribe();
                        } else {
                          await stop();
                        }
                      }),
                child: Text(heads == null ? 'Subscribe' : 'Stop'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SelectableText(result),
        ],
      ),
    ),
  );
}
