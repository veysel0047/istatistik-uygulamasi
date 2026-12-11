import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/olasilik.dart';

/// Python NaN/sonsuzu metin olarak yazar: "nan", "inf", "-inf".
double sayi(Object v) => v is num
    ? v.toDouble()
    : switch (v) { 'inf' => double.infinity, '-inf' => double.negativeInfinity, _ => double.nan };

/// Göreli hata; sıfıra çok yakın değerlerde mutlak.
Matcher yakin(double beklenen, {double goreli = 1e-9}) =>
    beklenen.isFinite ? closeTo(beklenen, beklenen.abs() * goreli + 1e-15) : equals(beklenen);

void main() {
  final vakalar = jsonDecode(File('test/hesap/olasilik_referans.json').readAsStringSync()) as List;

  for (final v in vakalar) {
    final ad = v['ad'] as String, prm = [for (final p in v['parametreler'] as List) (p as num).toDouble()];
    final d = dagilimOlustur(ad, prm);

    test('$ad $prm: yoğunluk, bdf, üst kuyruk, ters, moment scipy ile aynı', () {
      for (final n in v['noktalar'] as List) {
        final x = (n['x'] as num).toDouble();
        expect(d.yogunluk(x), yakin(sayi(n['yogunluk'])), reason: 'yoğunluk x=$x');
        expect(d.bdf(x), yakin(sayi(n['bdf'])), reason: 'bdf x=$x');
        expect(d.ust(x), yakin(sayi(n['ust'])), reason: 'üst x=$x');
      }
      for (final t in v['ters'] as List) {
        final p = (t['p'] as num).toDouble();
        expect(d.ters(p), yakin(sayi(t['x']), goreli: 1e-8), reason: 'ters p=$p');
      }
      for (final (adi, gercek, beklenen) in [
        ('ortalama', d.ortalama, sayi(v['ortalama'])),
        ('varyans', d.varyans, sayi(v['varyans'])),
      ]) {
        // Tanımsız momentlerde scipy nan ya da inf verir; uygulama da sonlu bir sayı vermemeli.
        if (beklenen.isFinite) {
          expect(gercek, yakin(beklenen), reason: adi);
        } else {
          expect(gercek.isFinite, isFalse, reason: adi);
        }
      }
    });
  }

  test('kesikli dağılımda P(X ≥ x) ve P(a ≤ X ≤ b) uçları dahil eder', () {
    final b = dagilimOlustur('binom', [10, 0.3]);
    expect(b.enAz(3), closeTo(1 - b.bdf(2), 1e-12));
    expect(b.arasi(2, 4), closeTo(b.yogunluk(2) + b.yogunluk(3) + b.yogunluk(4), 1e-12));
    expect(b.enAz(0), 1);
    final n = dagilimOlustur('normal', [0, 1]);
    expect(n.arasi(-1.96, 1.96), closeTo(0.9500042097, 1e-9));
    expect(n.arasi(2, 1), 0);
  });

  test('geçersiz parametre anlaşılır hata verir', () {
    for (final (ad, p) in [
      ('normal', [0.0, 0.0]),
      ('t', [-1.0]),
      ('binom', [2.5, 0.5]),
      ('binom', [10.0, 1.5]),
      ('poisson', [0.0]),
      ('duzgun', [3.0, 3.0]),
      ('f', [double.nan, 2.0]),
    ]) {
      expect(() => dagilimOlustur(ad, p), throwsFormatException, reason: '$ad $p');
    }
  });

  test('katalogdaki her dağılım varsayılan parametrelerle kurulur ve çizim aralığı sonludur', () {
    for (final t in dagilimKatalogu) {
      final d = dagilimOlustur(t.ad, [for (final p in t.parametreler) p.varsayilan]);
      final (a, b) = d.aralik;
      expect(a.isFinite && b.isFinite && a < b, isTrue, reason: t.ad);
    }
  });
}
