import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart' show AnalizHatasi;
import 'package:istatistik_app/cekirdek/hesap/makine_ogrenmesi.dart';
import 'package:istatistik_app/cekirdek/kod/kod_uretici.dart' show csvYaz;

/// Tekrarlanabilir deneme verisi: sürekli değişkenler, ikili ve üç sınıflı sonuç, üç belirgin küme.
Map<String, List<dynamic>> ornekVeri() {
  final r = math.Random(7);
  double z() => math.sqrt(-2 * math.log(1 - r.nextDouble())) * math.cos(2 * math.pi * r.nextDouble());
  const n = 120;
  final x1 = [for (var i = 0; i < n; i++) z()];
  final x2 = [for (var i = 0; i < n; i++) z()];
  final x3 = [for (var i = 0; i < n; i++) 2 + z()];
  final x4 = [for (var i = 0; i < n; i++) .6 * x1[i] + .8 * z()];
  return {
    'x1': x1,
    'x2': x2,
    'x3': [...x3.take(n - 1), null], // eksik değer: satır çıkarılmalı
    'x4': x4,
    'ikili': [
      for (var i = 0; i < n; i++) r.nextDouble() < 1 / (1 + math.exp(-(-.5 + 1.2 * x1[i] - .8 * x2[i] + .3 * x3[i]))) ? 1 : 0,
    ],
    'sinif': [for (var i = 0; i < n; i++) x1[i] + .3 * z() > .5 ? 'A' : (x2[i] + .3 * z() > 0 ? 'B' : 'C')],
    'b1': [for (var i = 0; i < n; i++) (i % 3) * 5 + z()],
    'b2': [for (var i = 0; i < n; i++) (i % 3 == 1 ? 6 : 0) + z()],
  };
}

void main() {
  final veri = ornekVeri();

  test('hatalar Türkçe ve anlaşılır', () {
    expect(() => lojistikRegresyon(veri, 'sinif', ['x1']), throwsA(isA<AnalizHatasi>()));
    expect(() => pca(veri, ['x1']), throwsA(isA<AnalizHatasi>()));
    expect(() => kOrtalamalar({'a': [1, 2]}, ['a'], 3), throwsA(isA<AnalizHatasi>()));
    expect(() => pca({'a': [1, 1, 1], 'b': [1, 2, 3]}, ['a', 'b']), throwsA(isA<AnalizHatasi>()));
    // Tam ayrışma: model yakınsamaz, bunu söyler.
    expect(
      () => lojistikRegresyon({'x': [1, 2, 3, 4, 5, 6], 'y': [0, 0, 0, 1, 1, 1]}, 'y', ['x']),
      throwsA(isA<AnalizHatasi>().having((e) => e.mesaj, 'mesaj', contains('tam ayrışma'))),
    );
  });

  test('k-ortalamalar aynı tohumla aynı sonucu verir; dirsek azalır', () {
    final a = kOrtalamalar(veri, ['b1', 'b2'], 3), b = kOrtalamalar(veri, ['b1', 'b2'], 3);
    expect(a.etiketler, b.etiketler);
    expect(a.boyutlar.fold(0, (x, y) => x + y), 120);
    final d = dirsek(veri, ['b1', 'b2'], enCok: 5);
    for (var i = 1; i < d.length; i++) {
      expect(d[i], lessThanOrEqualTo(d[i - 1] + 1e-9));
    }
  });

  test('PCA: özdeğerler toplamı değişken sayısı, skorların varyansı özdeğer', () {
    final s = pca(veri, ['x1', 'x2', 'x3', 'x4']);
    expect(s.toplam, closeTo(4, 1e-9));
    for (var b = 0; b < 4; b++) {
      final sk = [for (final r in s.skorlar) r[b]];
      final m = sk.reduce((a, c) => a + c) / sk.length;
      final v = sk.fold(0.0, (a, c) => a + (c - m) * (c - m)) / (sk.length - 1);
      expect(v, closeTo(s.ozdegerler[b], 1e-9));
    }
  });

  final python = File('../sunucu/.venv/Scripts/python.exe');
  test('statsmodels, numpy ve bağımsız CART/Lloyd referansıyla aynı', () async {
    final klasor = await Directory.systemTemp.createTemp('ml');
    addTearDown(() => klasor.delete(recursive: true));
    final csv = File('${klasor.path}/veri.csv')..writeAsStringSync(csvYaz(veri));
    final r = await Process.run(python.absolute.path, ['test/ml/ml_referans.py', csv.path]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    final ref = jsonDecode(r.stdout as String) as Map<String, dynamic>;

    final l = lojistikRegresyon(veri, 'ikili', ['x1', 'x2', 'x3']);
    final rl = ref['lojistik'];
    expect(l.n, rl['n']);
    for (var i = 0; i < 4; i++) {
      expect(l.katsayilar[i].b, closeTo(rl['b'][i], 1e-7));
      expect(l.katsayilar[i].se, closeTo(rl['se'][i], 1e-7));
    }
    expect(l.logOlabilirlik, closeTo(rl['llf'], 1e-8));
    expect(l.sifirLogOlabilirlik, closeTo(rl['llnull'], 1e-8));

    for (final (ad, std) in [('pca_kor', true), ('pca_kov', false)]) {
      final p = pca(veri, ['x1', 'x2', 'x3', 'x4'], standartla: std);
      for (var b = 0; b < 4; b++) {
        expect(p.ozdegerler[b], closeTo(ref[ad]['oz'][b], 1e-9), reason: ad);
        for (var j = 0; j < 4; j++) {
          expect(p.vektorler[b][j], closeTo(ref[ad]['vek'][b][j], 1e-7), reason: '$ad $b $j');
        }
      }
    }

    final k = kOrtalamalar(veri, ['b1', 'b2'], 3);
    expect(k.icKareler, closeTo(ref['kort']['ic'], 1e-8));
    expect(k.toplamKareler, closeTo(ref['kort']['toplam'], 1e-8));

    final a = kararAgaci(veri, 'sinif', ['x1', 'x2', 'x3']);
    Map<String, dynamic> yaz(AgacDugumu d) =>
        d.yaprak ? {'sayilar': d.sayilar} : {'j': d.degisken, 'esik': d.esik, 'sol': yaz(d.sol!), 'sag': yaz(d.sag!)};
    expect(jsonEncode(yaz(a.kok)), jsonEncode(ref['agac']));
    expect(a.onem.reduce((x, y) => x + y), closeTo(1, 1e-12));
    expect(a.dogruluk, greaterThan(.7));
  }, timeout: const Timeout(Duration(minutes: 2)), skip: python.existsSync() ? false : 'sunucu/.venv yok');
}
