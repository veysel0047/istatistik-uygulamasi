import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/depolama/csv_okuyucu.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/kod/kod_uretici.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/kod_lab/kod_lab_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sütun adında boşluk ve Türkçe harf: kodlardaki tırnaklama da sınanır.
final Map<String, List<dynamic>> ornekVeri = {
  'ön test': [5.1, 4.8, 6.2, 5.5, 4.9, 5.8, 6.0, 5.3, 4.7, 5.6, null, 5.0],
  'son_test': [5.9, 5.2, 6.8, 6.1, 5.0, 6.6, 6.3, 5.7, 5.4, 6.0, 6.2, 5.5],
  'c': [4.2, 4.9, 5.1, 4.4, 4.0, 5.3, 4.6, 4.8, 4.1, 5.0, 4.7, 4.3],
  'cinsiyet': ['E', 'K', 'E', 'K', 'E', 'K', 'E', 'K', 'E', 'K', 'E', 'K'],
  'tercih': ['evet', 'hayır', 'evet', 'evet', 'hayır', 'hayır', 'evet', 'hayır', 'evet', 'evet', 'hayır', 'hayır'],
  'gecti': [0, 1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0],
};

Map<String, Object> degerler(KodSablonu s) => {
      for (final p in s.parametreler)
        p.ad: switch ((s.kimlik, p.ad)) {
          ('frekans', _) => 'tercih',
          ('ki_kare', 'sutun1') => 'cinsiyet',
          ('ki_kare', 'sutun2') => 'tercih',
          ('lojistik', 'y') => 'gecti',
          ('lojistik', 'xler') => ['son_test'],
          ('regresyon', 'y') => 'ön test',
          ('regresyon', 'xler') => ['son_test', 'c'],
          (_, 'mu') => 5,
          (_, 'kutu_sayisi') => 5,
          (_, 'sutunlar') => ['ön test', 'son_test', 'c'],
          (_, 'sutun2' || 'y') => 'son_test',
          _ => 'ön test',
        },
    };

/// Uygulamanın aynı analizi: (parametreler, sonuçtaki istatistik).
const _karsilik = {
  'normallik': ({'sutun': 'ön test'}, 'W'),
  't_tek': ({'sutun': 'ön test', 'mu': 5}, 't'),
  't_bagimsiz': ({'sutun1': 'ön test', 'sutun2': 'son_test'}, 't'),
  't_eslestirilmis': ({'sutun1': 'ön test', 'sutun2': 'son_test'}, 't'),
  'anova': ({'sutunlar': ['ön test', 'son_test', 'c']}, 'F'),
  'pearson': ({'x': 'ön test', 'y': 'son_test', 'yontem': 'pearson'}, 'r'),
  'spearman': ({'x': 'ön test', 'y': 'son_test', 'yontem': 'spearman'}, 'r'),
  'ki_kare': ({'sutun1': 'cinsiyet', 'sutun2': 'tercih'}, 'ki_kare'),
};

void main() {
  test('her şablon her dilde kod üretir ve seçilen sütunları kullanır', () {
    expect(kodSablonlari.map((s) => s.kimlik).toSet(), hasLength(kodSablonlari.length));
    for (final s in kodSablonlari) {
      if (s.analiz != null) expect(yerelKatalog.any((a) => a['ad'] == s.analiz), isTrue, reason: s.kimlik);
      final d = degerler(s);
      for (final dil in Dil.values) {
        final kod = s.uret(dil, d);
        expect(kod, isNot(contains('null')), reason: '${s.kimlik} ${dil.ad}');
        for (final v in d.values) {
          for (final ad in v is List ? v : [v]) {
            if (ad is String) expect(kod, contains(ad), reason: '${s.kimlik} ${dil.ad}: $ad');
          }
        }
      }
    }
    // Tırnak içeren sütun adı kaçışla yazılır.
    final t = kodSablonu('t_tek')!.uret(Dil.r, {'sutun': 'a"b', 'mu': 1.5});
    expect(t, contains(r'veri[["a\"b"]], mu = 1.5'));
  });

  test('CSV yazıcı: okuyucuyla gidiş-dönüş', () {
    final v = {
      'ad, soyad': ['Ayşe "A"', 'satır\nsonu', null],
      'x': [1, 2.5, 3.0],
    };
    final geri = csvOku(csvYaz(v));
    expect(geri.keys, ['ad, soyad', 'x']);
    expect(geri['ad, soyad'], ['Ayşe "A"', 'satır\nsonu', null]);
    expect(geri['x'], [1, 2.5, 3]);
    expect(csvOku(csvYaz(ornekVeri))['ön test']![10], isNull);
  });

  final python = File('../sunucu/.venv/Scripts/python.exe');
  test('üretilen Python kodları çalışır ve uygulamayla aynı istatistiği verir', () async {
    final klasor = await Directory.systemTemp.createTemp('kod_lab');
    addTearDown(() => klasor.delete(recursive: true));
    await File('${klasor.path}/veri.csv').writeAsString(csvYaz(ornekVeri));
    // Grafik kodları pencere açmasın; matplotlib yoksa sahte nesne kullanılır.
    const onEk = "import sys, unittest.mock as _m\n"
        "try:\n    import matplotlib; matplotlib.use('Agg')\n"
        "except ImportError:\n"
        "    sys.modules['matplotlib'] = _m.MagicMock(); sys.modules['matplotlib.pyplot'] = _m.MagicMock()\n";
    for (final s in kodSablonlari) {
      final kod = s.uret(Dil.python, degerler(s));
      final r = await Process.run(python.absolute.path, ['-c', onEk + kod],
          workingDirectory: klasor.path, environment: {'PYTHONIOENCODING': 'utf-8'});
      expect(r.exitCode, 0, reason: '${s.kimlik}\n$kod\n${r.stderr}');
      if (_karsilik[s.kimlik] case (final p, final anahtar)) {
        final ad = s.analiz!;
        final beklenen = (hesapla(ad, ornekVeri, p)[anahtar] as num).toString();
        expect(r.stdout as String, contains(beklenen.substring(0, 6)), reason: '${s.kimlik}: $beklenen\n${r.stdout}');
      }
    }
  }, skip: python.existsSync() ? false : 'sunucu/.venv yok', timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('Kod Lab: veri yokken elle ad, veriyle sütun seçimi ve dil değişimi (360 dp)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = kodSablonu('anova')!;
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: KodEkrani(s)));
    expect(find.textContaining('"grup1", "grup2", "grup3"'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'a');
    await t.pump();
    expect(find.text('"Gruplar (her sütun bir grup)" için en az 2 sütun seç'), findsOneWidget);

    VeriDeposu.ornek.ekle({'x': [1, 2], 'y y': [3, 4]});
    addTearDown(VeriDeposu.ornek.temizle);
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: KodEkrani(kodSablonu('regresyon')!, key: UniqueKey())));
    await t.pumpAndSettle();
    expect(find.textContaining('lm(`x` ~ `y y`'), findsOneWidget);
    // Çipi kaldırıp yeniden seçmek (eski hata: ".." önceliği yüzünden seçim hep siliniyordu).
    await t.tap(find.widgetWithText(FilterChip, 'y y'));
    await t.pumpAndSettle();
    expect(find.text('"Bağımsız (X)" için en az 1 sütun seç'), findsOneWidget);
    await t.tap(find.widgetWithText(FilterChip, 'y y'));
    await t.pumpAndSettle();
    expect(find.textContaining('lm(`x` ~ `y y`'), findsOneWidget);
    await t.tap(find.text('SPSS'));
    await t.pumpAndSettle();
    expect(find.textContaining('/DEPENDENT x'), findsOneWidget);
    expect(find.text('Veriyi veri.csv olarak kaydet'), findsOneWidget);
    String? pano;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') pano = (c.arguments as Map)['text'] as String;
      return null;
    });
    await t.tap(find.text('Kopyala'));
    await t.pumpAndSettle();
    expect(find.text('SPSS kodu kopyalandı'), findsOneWidget);
    expect(pano, startsWith('* Doğrusal regresyon.'));
    expect(t.takeException(), isNull);
  });
}
