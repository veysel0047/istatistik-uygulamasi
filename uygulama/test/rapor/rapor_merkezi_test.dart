import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/tercihler.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/rapor/apa.dart';
import 'package:istatistik_app/cekirdek/rapor/rapor_belgesi.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/rapor/rapor_merkezi.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart' show TtfParser;
import 'package:shared_preferences/shared_preferences.dart';

/// Yöntem sayfasının örnek verisiyle analiz çalıştırılıp geçmişe yazılır (analiz ekranının yaptığı gibi).
Future<void> analizEkle(String ad) async {
  final t = yerelKatalog.firstWhere((a) => a['ad'] == ad);
  final j = jsonDecode(File('assets/icerik/yontemler/$ad.json').readAsStringSync());
  final veri = (j['ornek']['veri'] as Map).cast<String, List<dynamic>>();
  final p = (j['ornek']['parametreler'] as Map).cast<String, dynamic>();
  final s = hesapla(ad, veri, p);
  await Tercihler.ornek.kullanildi(ad, t['baslik'] as String,
      sonuc: s, rapor: apaRaporu(ad, t['baslik'] as String, veri, p, s).toJson());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Tercihler.ornek.yukle();
  });

  test('rapor geçmişe yazılır, uygulama yeniden açılınca okunur; tablolar sırayla numaralanır', () async {
    await analizEkle('anova');
    await analizEkle('t_tek');
    await analizEkle('regresyon');
    await Tercihler.ornek.yukle();
    final bolumler = [for (final g in Tercihler.ornek.gecmis.reversed) ApaRaporu.fromJson(g.rapor!)];
    final metin = raporMetni('Bulgular', bolumler);
    expect(metin, contains('(grup istatistikleri: Tablo 1)'));
    expect(metin, contains('(katsayılar: Tablo 2)'));
    expect(metin, isNot(contains('{tablo}')));
    expect(metin, contains('Tablo 2\n'));
  });

  test('eski (raporsuz) geçmiş kaydı okunabilir', () async {
    SharedPreferences.setMockInitialValues({
      'analiz_gecmisi': jsonEncode([
        {'ad': 't_tek', 'baslik': 'T', 'zaman': '2026-01-01T00:00:00.000', 'sonuc': {'t': 1}},
      ]),
    });
    await Tercihler.ornek.yukle();
    expect(Tercihler.ornek.gecmis.single.rapor, isNull);
  });

  test('PDF üretilir ve yazı tipi rapordaki tüm karakterleri içerir', () async {
    for (final ad in ['ki_kare', 'regresyon', 'anova', 'sacilim']) {
      await analizEkle(ad);
    }
    final bolumler = [for (final g in Tercihler.ornek.gecmis) ApaRaporu.fromJson(g.rapor!)];
    final pdf = await raporPdf('Bulgular — Şubat İçin Öğrenci Çalışması', bolumler);
    expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');

    final metin = '${raporMetni('Bulgular — Şubat İçin Öğrenci Çalışması', bolumler)}çğıöşüÇĞİÖŞÜ';
    for (final f in ['Inter-Regular.ttf', 'Inter-Bold.ttf']) {
      final yazi = TtfParser((await rootBundle.load('assets/fontlar/$f')));
      final eksik = {
        for (final c in metin.runes)
          if (c > 32 && !yazi.charToGlyphIndexMap.containsKey(c)) String.fromCharCode(c),
      };
      expect(eksik, isEmpty, reason: f);
    }
  });

  testWidgets('Rapor Merkezi: önizleme, bölüm çıkarma, kopyalama (360 dp)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await analizEkle('t_tek');
      await analizEkle('anova');
    });
    String? pano;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') pano = (c.arguments as Map)['text'] as String;
      return null;
    });

    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const RaporMerkezi()));
    await t.pumpAndSettle();
    expect(find.text('BÖLÜMLER (2 / 2)'), findsOneWidget);
    expect(find.textContaining('t(9) = 2,06', findRichText: true), findsOneWidget);

    await t.tap(find.text('Tek örneklem t-testi').first);
    await t.pumpAndSettle();
    expect(find.text('BÖLÜMLER (1 / 2)'), findsOneWidget);
    expect(find.textContaining('t(9) = 2,06', findRichText: true), findsNothing);

    await t.tap(find.byTooltip('Metni kopyala'));
    await t.pumpAndSettle();
    expect(pano, startsWith('Bulgular\n'));
    expect(pano, contains('F(2, 12) = 13,48'));
    expect(pano, isNot(contains('t(9)')));
    expect(t.takeException(), isNull);
  });

  testWidgets('geçmiş boşken yönlendirme gösterilir, PDF kapalı', (t) async {
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const RaporMerkezi()));
    await t.pumpAndSettle();
    expect(find.text('Rapora eklenecek analiz yok'), findsOneWidget);
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'PDF')).onPressed, isNull);
  });
}
