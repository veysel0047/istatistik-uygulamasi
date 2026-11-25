import 'package:flutter/material.dart';

import 'api.dart';
import 'veri_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.yukle();
  runApp(const IstatistikApp());
}

class IstatistikApp extends StatelessWidget {
  const IstatistikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'İstatistik',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: Colors.indigo, brightness: Brightness.dark, useMaterial3: true),
      home: const VeriEkrani(),
    );
  }
}
