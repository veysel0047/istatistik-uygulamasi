import 'dart:convert';
import 'dart:io';

import 'package:flutter_math_fork/tex.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/icerik/yontem_icerigi.dart';

/// "tablo.0.ortalama" gibi bir yolu sonuç haritasında izler.
Object? yol(Object? kok, String yol) {
  for (final p in yol.split('.')) {
    kok = switch (kok) {
      Map m => m[p],
      List l => l[int.parse(p)],
      _ => null,
    };
  }
  return kok;
}

void main() {
  final klasor = Directory('assets/icerik/yontemler');
  final dosyalar = {for (final f in klasor.listSync().whereType<File>()) f.uri.pathSegments.last: f};

  test('katalogdaki her yöntemin içerik dosyası var', () {
    for (final t in yerelKatalog) {
      expect(dosyalar.keys, contains('${t['ad']}.json'), reason: t['ad'] as String);
    }
  });

  for (final MapEntry(key: ad, value: dosya) in dosyalar.entries) {
    group(ad, () {
      late YontemIcerigi i;
      setUpAll(() => i = YontemIcerigi.fromJson(jsonDecode(dosya.readAsStringSync()) as Map<String, dynamic>));

      test('zorunlu bölümler dolu', () {
        expect('${i.ad}.json', ad);
        expect(yerelKatalog.any((t) => t['ad'] == i.ad), isTrue, reason: 'katalogda yok');
        for (final (bolum, deger) in [
          ('ozet', i.ozet), ('tanim', i.tanim), ('apa', i.apa),
          ('kod.r', i.kod.r), ('kod.python', i.kod.python), ('kod.spss', i.kod.spss),
        ]) {
          expect(deger.trim(), isNotEmpty, reason: bolum);
        }
        for (final (bolum, liste) in [
          ('neden', i.neden), ('varsayimlar', i.varsayimlar), ('formuller', i.formuller), ('yorum', i.yorum),
          ('alistirmalar', i.alistirmalar), ('kaynaklar', i.kaynaklar), ('ornek.adimlar', i.ornek.adimlar),
        ]) {
          expect(liste, isNotEmpty, reason: bolum);
        }
        expect(i.ornek.beklenen, isNotEmpty);
      });

      test('örnek veri uygulamada hesaplanınca içerikteki sayılar çıkar', () {
        final sonuc = hesapla(i.ad, i.ornek.veri, i.ornek.parametreler);
        for (final MapEntry(key: k, value: v) in i.ornek.beklenen.entries) {
          final gercek = yol(sonuc, k);
          if (v is num) {
            expect(gercek, isA<num>(), reason: k);
            // İçerikte sayılar 3–4 anlamlı basamakla yazılır.
            expect((gercek as num).toDouble(), closeTo(v.toDouble(), v.abs() * 1e-3 + 1e-4), reason: k);
          } else {
            expect(gercek, v, reason: k);
          }
        }
      });

      test('her formül LaTeX olarak çözümlenir', () {
        final texler = [
          for (final f in i.formuller) f.tex,
          for (final a in i.ornek.adimlar) ?a.tex,
          if (i.hipotezler case final h?) ...[h.h0, h.h1],
        ];
        for (final tex in texler) {
          expect(() => TexParser(tex, const TexParserSettings()).parse(), returnsNormally, reason: tex);
        }
      });
    });
  }
}
