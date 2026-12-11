import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/rapor/apa.dart';

/// Yöntem sayfalarındaki (uygulamanın hesabıyla doğrulanmış) APA örneklerinden alınan istatistik parçaları.
const _beklenen = {
  'tanimlayici': ['M = 41,00', 'SS = 18,83', 'n = 10'],
  'normallik': ['W(10) = 0,97', 'p = ,930', 'sapmamaktadır'],
  't_tek': ['M = 73,00', 'SS = 4,59', 't(9) = 2,06', 'p = ,069', 'd = 0,65', 'farklı değildir'],
  't_bagimsiz': ['M = 82,75', 'SS = 5,04', 'M = 72,80', 'SS = 3,52', 't(12,11) = 4,74', 'p < ,001', 'd = 2,34'],
  't_eslestirilmis': ['M = 26,75', 'SS = 3,11', 'M = 23,88', 'SS = 2,53', 't(7) = 6,00', 'p < ,001', 'dz = 2,12'],
  'anova': ['F(2, 12) = 13,48', 'p < ,001', 'η² = ,69'],
  'ki_kare': ['χ²(1, N = 30) = 3,23', 'p = ,072', 'V = ,40', 'bulunmamıştır'],
  'korelasyon': ['r(8) = ,96', 'p < ,001', 'pozitif', 'güçlü'],
  'regresyon': ['R² = ,89', 'düzeltilmiş R² = ,87', 'F(2, 9) = 38,21', 'p < ,001'],
  'histogram': ['n = 20', '5 eşit genişlikte aralık'],
  'kutu': ['Mdn = 35,00', 'ÇAA = 13,75', 'Mdn = 47,50', '1 olası aykırı değer'],
  'sacilim': ['ŷ = −112,71 + 1,04x'],
};

void main() {
  test('sayı biçimleri', () {
    expect(sayi(4.5), '4,50');
    expect(sayi(-1), '−1,00');
    expect(sayi(-0.001), '0,00'); // yuvarlanınca sıfırsa eksi yazılmaz
    expect(sifirsiz(.456), ',46');
    expect(sifirsiz(-.456), '−,46');
    expect(sifirsiz(.0693, 3), ',069');
    expect(pDegeri(.0004), 'p < ,001');
    expect(pDegeri(.032), 'p = ,032');
    expect(sd(9), '9');
    expect(sd(12.1149), '12,11');
  });

  test('her analiz için APA metni yöntem sayfasındaki doğrulanmış örnekle tutar', () {
    expect(_beklenen.keys.toSet(), {for (final t in yerelKatalog) t['ad']});
    for (final t in yerelKatalog) {
      final ad = t['ad'] as String;
      final j = jsonDecode(File('assets/icerik/yontemler/$ad.json').readAsStringSync());
      final veri = (j['ornek']['veri'] as Map).cast<String, List<dynamic>>();
      final p = (j['ornek']['parametreler'] as Map).cast<String, dynamic>();
      final r = apaRaporu(ad, t['baslik'] as String, veri, p, hesapla(ad, veri, p));
      for (final parca in _beklenen[ad]!) {
        expect(r.metin, contains(parca), reason: '$ad: ${r.metin}');
      }
      expect(r.metin, isNot(contains(r'$')), reason: ad);
      expect(r.metin[0], r.metin[0].toUpperCase(), reason: ad);
      // Saklama: JSON'a yazılıp okununca aynı kalır.
      final geri = ApaRaporu.fromJson(jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>);
      expect(geri.toJson(), r.toJson());
    }
  });

  test('tablolar: başlık satırı ile her satır aynı genişlikte', () {
    final veri = {
      'a': [1, 2, 3, 4, 5],
      'b': [2, 3, 5, 7, 11],
      'c': [10, 9, 8, 6, 5],
    };
    for (final (ad, p) in [
      ('tanimlayici', {'sutunlar': ['a', 'b']}),
      ('anova', {'sutunlar': ['a', 'b', 'c'], 'alfa': .05}),
      ('regresyon', {'y': 'a', 'x': ['b', 'c']}),
    ]) {
      final t = apaRaporu(ad, ad, veri, p, hesapla(ad, veri, p)).tablo!;
      for (final s in t.satirlar) {
        expect(s, hasLength(t.sutunlar.length), reason: ad);
      }
    }
  });
}
