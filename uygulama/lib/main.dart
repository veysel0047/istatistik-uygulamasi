import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'cekirdek/ayarlar/tercihler.dart';
import 'cekirdek/depolama/veri_deposu.dart';
import 'cekirdek/tasarim/tema.dart';
import 'kabuk.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.yukle();
  await Tema.yukle();
  await Tercihler.ornek.yukle();
  await VeriDeposu.ornek.yukle();
  runApp(const IstatistikApp());
}

class IstatistikApp extends StatelessWidget {
  const IstatistikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TemaSecimi>(
      valueListenable: Tema.secim,
      builder: (context, secim, _) => MaterialApp(
        title: 'İstatistik',
        debugShowCheckedModeBanner: false,
        themeMode: Tema.mod(secim),
        theme: Tema.acik,
        darkTheme: secim == TemaSecimi.amoled ? Tema.amoled : Tema.koyu,
        home: const Kabuk(),
      ),
    );
  }
}
