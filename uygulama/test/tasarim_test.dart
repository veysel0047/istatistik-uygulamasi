import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/bilesenler/durumlar.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/cekirdek/tasarim/tokenlar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double kontrast(Color a, Color b) {
  final (l1, l2) = (a.computeLuminance(), b.computeLuminance());
  return (l1 > l2 ? l1 + .05 : l2 + .05) / (l1 > l2 ? l2 + .05 : l1 + .05);
}

void main() {
  group('tema', () {
    final temalar = {'açık': Tema.acik, 'koyu': Tema.koyu, 'amoled': Tema.amoled};

    test('marka renkleri doğru yerde', () {
      expect(Tema.acik.colorScheme.primary, Renkler.birincil);
      expect(Tema.acik.colorScheme.tertiary, Renkler.vurgu);
      expect(Tema.acik.scaffoldBackgroundColor, Renkler.acikZemin);
      expect(Tema.acik.cardTheme.color, Renkler.yuzey);
      expect(Tema.koyu.scaffoldBackgroundColor, Renkler.koyuZemin);
      expect(Tema.amoled.scaffoldBackgroundColor, Renkler.amoledZemin);
    });

    for (final MapEntry(key: ad, value: t) in temalar.entries) {
      test('$ad: metin ve vurgu kontrastı WCAG AA', () {
        final cs = t.colorScheme;
        expect(kontrast(cs.onSurface, cs.surface), greaterThanOrEqualTo(7), reason: 'gövde metni');
        expect(kontrast(cs.onSurfaceVariant, cs.surface), greaterThanOrEqualTo(4.5), reason: 'ikincil metin');
        expect(kontrast(cs.primary, cs.surface), greaterThanOrEqualTo(4.5), reason: 'birincil renk');
        expect(kontrast(cs.onPrimary, cs.primary), greaterThanOrEqualTo(4.5), reason: 'dolu düğme');
        expect(kontrast(cs.onSurface, t.cardTheme.color!), greaterThanOrEqualTo(7), reason: 'kart metni');
      });
    }

    test('eski kayıt (ThemeMode sırası) aynı anlama gelir, AMOLED eklenir', () async {
      for (final (kayit, beklenen) in [(0, TemaSecimi.sistem), (1, TemaSecimi.acik), (2, TemaSecimi.koyu), (3, TemaSecimi.amoled)]) {
        SharedPreferences.setMockInitialValues({'tema': kayit});
        await Tema.yukle();
        expect(Tema.secim.value, beklenen);
      }
    });

    test('düğme dört temayı sırayla gezer ve kaydeder', () async {
      SharedPreferences.setMockInitialValues({});
      await Tema.yukle();
      final gorulen = <TemaSecimi>[];
      for (var i = 0; i < 4; i++) {
        await Tema.degistir();
        gorulen.add(Tema.secim.value);
      }
      expect(gorulen, [TemaSecimi.koyu, TemaSecimi.amoled, TemaSecimi.acik, TemaSecimi.sistem]);
      expect((await SharedPreferences.getInstance()).getInt('tema'), TemaSecimi.sistem.index);
    });
  });

  group('ortak bileşenler', () {
    Future<void> ciz(WidgetTester t, Widget w, ThemeData tema) async {
      await t.pumpWidget(MaterialApp(theme: tema, home: Scaffold(body: w)));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
    }

    testWidgets('boş durum, hata durumu ve yeniden dene', (t) async {
      for (final tema in [Tema.acik, Tema.koyu, Tema.amoled]) {
        await ciz(t, const BosDurum(ikon: Icons.inbox, baslik: 'Boş', aciklama: 'Açıklama'), tema);
        expect(find.text('Boş'), findsOneWidget);

        var denendi = 0;
        await ciz(t, HataDurumu(mesaj: 'Sunucuya ulaşılamadı', yenidenDene: () => denendi++), tema);
        await t.tap(find.text('Yeniden dene'));
        expect(denendi, 1);
      }
    });

    testWidgets('iskelet animasyonu döner, "animasyonları kapat" açıkken durur', (t) async {
      await ciz(t, Iskelet.liste(adet: 3), Tema.acik);
      expect(find.bySemanticsLabel('Yükleniyor'), findsWidgets);

      await t.pumpWidget(MaterialApp(
        theme: Tema.acik,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Iskelet.liste(adet: 3)),
        ),
      ));
      expect(t.hasRunningAnimations, isFalse);
    });
  });
}
