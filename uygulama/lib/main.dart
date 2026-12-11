import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'cekirdek/ayarlar/ayarlar.dart';
import 'cekirdek/ayarlar/tercihler.dart';
import 'cekirdek/depolama/veri_deposu.dart';
import 'cekirdek/tasarim/tema.dart';
import 'kabuk.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.yukle();
  await Tema.yukle();
  await Ayarlar.ornek.yukle();
  await Tercihler.ornek.yukle();
  await VeriDeposu.ornek.yukle();
  runApp(const IstatistikApp());
}

class IstatistikApp extends StatelessWidget {
  const IstatistikApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ayar = Ayarlar.ornek;
    return ListenableBuilder(
      listenable: Listenable.merge([Tema.secim, ayar]),
      builder: (context, _) {
        final secim = Tema.secim.value;
        ThemeData tema(Brightness b, {bool amoled = false}) =>
            Tema.olustur(b, amoled: amoled, tohum: ayar.vurgu, animasyonsuz: ayar.animasyonAzalt);
        return MaterialApp(
          title: 'İstatistik',
          debugShowCheckedModeBanner: false,
          themeMode: Tema.mod(secim),
          theme: tema(Brightness.light),
          darkTheme: tema(Brightness.dark, amoled: secim == TemaSecimi.amoled),
          // Uygulama içi yazı boyutu sistemdekinin üzerine çarpan olarak eklenir;
          // "animasyonları azalt" sistem ayarıyla birleştirilir.
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(mq.textScaler.scale(14) / 14 * ayar.yaziOlcegi),
                disableAnimations: mq.disableAnimations || ayar.animasyonAzalt,
              ),
              child: child!,
            );
          },
          home: const Kabuk(),
        );
      },
    );
  }
}
