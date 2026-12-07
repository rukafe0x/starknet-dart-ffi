import 'package:material_ui/material_ui.dart';

import '../../../tool/http_devnet_smoke.dart' as smoke;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const endpoint = String.fromEnvironment(
    'STARKNET_HTTP',
    defaultValue: 'http://127.0.0.1:15558/rpc',
  );
  await smoke.main([endpoint]);
  debugPrint('Starknet Android read-only HTTP integration passed');
  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Read-only Devnet integration passed')),
      ),
    ),
  );
}
