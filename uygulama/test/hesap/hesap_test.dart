import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/hesap/dagilimlar.dart';

/// Referans değerler sunucunun scipy/statsmodels kodundan üretilir: test/hesap/referans_uret.py
void main() {
  final ref = jsonDecode(File('test/hesap/referans.json').readAsStringSync()) as Map<String, dynamic>;
  final veri = (ref['veri'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as List<dynamic>));

  /// Sayılarda göreli 1e-8 (sıfıra yakınsa mutlak 1e-12) tolerans; gerisi birebir.
  void karsilastir(Object? gercek, Object? beklenen, String yol) {
    if (beklenen is num && gercek is num) {
      final fark = (gercek - beklenen).abs();
      expect(fark <= 1e-8 * beklenen.abs() || fark <= 1e-12, isTrue,
          reason: '$yol: $gercek ≠ $beklenen (fark $fark)');
    } else if (beklenen is Map) {
      expect((gercek as Map).keys.toSet(), beklenen.keys.toSet(), reason: yol);
      for (final k in beklenen.keys) {
        karsilastir(gercek[k], beklenen[k], '$yol.$k');
      }
    } else if (beklenen is List) {
      expect((gercek as List).length, beklenen.length, reason: '$yol uzunluk');
      for (var i = 0; i < beklenen.length; i++) {
        karsilastir(gercek[i], beklenen[i], '$yol[$i]');
      }
    } else {
      expect(gercek, beklenen, reason: yol);
    }
  }

  group('analizler scipy ile aynı sonucu verir', () {
    for (final (i, d) in (ref['durumlar'] as List).cast<Map<String, dynamic>>().indexed) {
      final ad = d['ad'] as String;
      test('$i $ad ${jsonEncode(d['parametreler'])}', () {
        final p = d['parametreler'] as Map<String, dynamic>;
        if (d.containsKey('hata')) {
          expect(() => hesapla(ad, veri, p),
              throwsA(isA<AnalizHatasi>().having((e) => e.mesaj, 'mesaj', d['hata'])));
        } else {
          karsilastir(hesapla(ad, veri, p), d['sonuc'], ad);
        }
      });
    }
  });

  test('dağılım fonksiyonları', () {
    for (final d in (ref['dagilimlar'] as List).cast<Map<String, dynamic>>()) {
      final x = (d['x'] as List).map((v) => (v as num).toDouble()).toList();
      final sonuc = switch (d['f']) {
        'tIkiYonlu' => tIkiYonlu(x[0], x[1]),
        'fUst' => fUst(x[0], x[1], x[2]),
        'kiKareUst' => kiKareUst(x[0], x[1]),
        'normalBdf' => normalBdf(x[0]),
        'normalTers' => normalTers(x[0]),
        'betaI' => betaI(x[0], x[1], x[2]),
        _ => throw StateError('${d['f']}'),
      };
      karsilastir(sonuc, d['d'], '${d['f']}${d['x']}');
    }
  });

  test('katalog sunucudakiyle aynı 12 analiz', () {
    expect(yerelKatalog.map((a) => a['ad']), [
      'tanimlayici', 'normallik', 't_tek', 't_bagimsiz', 't_eslestirilmis', 'anova',
      'ki_kare', 'korelasyon', 'regresyon', 'histogram', 'kutu', 'sacilim',
    ]);
  });
}
