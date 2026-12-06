import 'package:flutter/material.dart';
import 'package:sn_bridge_probe/probe.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final result = await runBridgeProbe();
  debugPrint(result);
  runApp(MaterialApp(home: Scaffold(body: Center(child: Text(result)))));
}
