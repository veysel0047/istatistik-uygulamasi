import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'veri_ekrani.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.yukle();
  await Tema.yukle();
  runApp(const IstatistikApp());
}

class IstatistikApp extends StatelessWidget {
  const IstatistikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: Tema.mod,
      builder: (context, mod, _) => MaterialApp(
        themeMode: mod,
        title: 'İstatistik',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: const VeriEkrani(),
      ),
    );
  }
}

/// Açık / koyu / sistem teması; seçim telefonda saklanır.
class Tema {
  static final mod = ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    mod.value = ThemeMode.values[p.getInt('tema') ?? ThemeMode.system.index];
  }

  /// Sistem → koyu → açık → sistem
  static Future<void> degistir() async {
    const sira = [ThemeMode.system, ThemeMode.dark, ThemeMode.light];
    mod.value = sira[(sira.indexOf(mod.value) + 1) % sira.length];
    final p = await SharedPreferences.getInstance();
    await p.setInt('tema', mod.value.index);
  }

  static IconData get ikon => switch (mod.value) {
    ThemeMode.dark => Icons.dark_mode,
    ThemeMode.light => Icons.light_mode,
    ThemeMode.system => Icons.brightness_auto,
  };
}

class TemaDugmesi extends StatelessWidget {
  const TemaDugmesi({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: Tema.mod,
    builder: (_, mod, _) => IconButton(
      tooltip: switch (mod) {
        ThemeMode.dark => 'Koyu tema',
        ThemeMode.light => 'Açık tema',
        ThemeMode.system => 'Sistem teması',
      },
      icon: Icon(Tema.ikon),
      onPressed: Tema.degistir,
    ),
  );
}
