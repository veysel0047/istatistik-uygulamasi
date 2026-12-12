import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../erisilebilirlik/ekranlar.dart';

/// Telefon, katlanabilir ve tablette ana ekranların görüntüsü `goldenler/` ile karşılaştırılır.
/// Güncellemek için: flutter test test/ekran_goruntusu --update-goldens
// shortcut: yazı tipi çizimi işletim sistemine göre birkaç piksel değişir; goldenler Windows'ta
// üretildi, CI (Ubuntu) atlar. CI'da da istenirse goldenler Linux'ta yeniden üretilmeli.
void main() {
  setUpAll(() async {
    if (!Platform.isWindows) return; // goldenler Windows'ta üretildi; diğer sistemlerde testler atlanır
    Future<void> yukle(String aile, List<String> yollar) async {
      final l = FontLoader(aile);
      for (final y in yollar) {
        l.addFont(Future.value(ByteData.sublistView(File(y).readAsBytesSync())));
      }
      await l.load();
    }

    await yukle('Inter', [for (final a in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fontlar/Inter-$a.ttf']);
    final flutter = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
    await yukle('MaterialIcons', ['$flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
    goldenFileComparator = _Toleransli(Uri.file('${Directory.current.path}/test/ekran_goruntusu/ekran_goruntusu_test.dart'));
  });

  const cihazlar = {'telefon': Size(360, 800), 'katlanabilir': Size(673, 841), 'tablet': Size(1280, 800)};
  const ekranAdlari = ['sekme:anaSayfa', 'sekme:veri', 'sekme:analiz', 'sonuc:sacilim', 'sonuc:regresyon', 'sonuc:ki_kare', 'ml:kortalamalar'];

  for (final ad in ekranAdlari) {
    for (final MapEntry(key: cihaz, value: boyut) in cihazlar.entries) {
      testWidgets('ekran görüntüsü $ad · $cihaz', (t) async {
        SharedPreferences.setMockInitialValues({});
        VeriDeposu.klasor = () async => null;
        VeriDeposu.ornek.uygula(ornekVeri);
        t.view.physicalSize = boyut * 2;
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        Kabuk.sekme.value = sekmesi(ad)?.index ?? 0;
        await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: Tema.acik, home: ekranlar()[ad]!()));
        for (var i = 0; i < 20; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldenler/${ad.replaceAll(':', '_')}_$cihaz.png'));
      }, skip: !Platform.isWindows);
    }
  }
}

/// Kenar yumuşatma farkları testi düşürmesin: piksellerin %0,5'ine kadar fark kabul.
class _Toleransli extends LocalFileComparator {
  _Toleransli(super.testFile);

  @override
  Future<bool> compare(Uint8List resim, Uri golden) async {
    final sonuc = await GoldenFileComparator.compareLists(resim, await getGoldenBytes(golden));
    if (sonuc.passed || sonuc.diffPercent <= 0.005) {
      sonuc.dispose();
      return true;
    }
    final hata = await generateFailureOutput(sonuc, golden, basedir);
    sonuc.dispose();
    throw FlutterError(hata);
  }
}
