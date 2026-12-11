import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/hesaplayicilar.dart';

Matcher yakin(num beklenen, [double goreli = 1e-9]) => closeTo(beklenen.toDouble(), beklenen.abs() * goreli + 1e-13);

void main() {
  final ref = jsonDecode(File('test/hesap/hesaplayici_referans.json').readAsStringSync()) as Map<String, dynamic>;
  TTestTuru tur(String s) => s == 'tek' ? TTestTuru.tekOrneklem : TTestTuru.bagimsiz;

  test('ortalama için güven aralığı scipy t ile aynı', () {
    for (final v in ref['ortalama_ga'] as List) {
      final [ort, s, n, g] = v['girdi'] as List;
      final r = ortalamaGuvenAraligi((ort as num).toDouble(), (s as num).toDouble(), n as int, (g as num).toDouble());
      expect(r.alt, yakin(v['alt']), reason: '$v');
      expect(r.ust, yakin(v['ust']), reason: '$v');
    }
  });

  test('oran için Wilson aralığı statsmodels ile aynı', () {
    for (final v in ref['oran_ga'] as List) {
      final [x, n, g] = v['girdi'] as List;
      final r = oranGuvenAraligi(x as int, n as int, (g as num).toDouble());
      expect(r.alt, yakin(v['alt']), reason: '$v');
      expect(r.ust, yakin(v['ust']), reason: '$v');
    }
  });

  test('merkezî olmayan t birikimli dağılımı scipy nct ile aynı', () {
    for (final v in ref['nct'] as List) {
      final [t, sd, nc] = [for (final e in v['girdi'] as List) (e as num).toDouble()];
      expect(nctBdf(t, sd, nc), yakin(v['bdf'], 1e-8), reason: '$v');
    }
  });

  test('t-testi gücü statsmodels ile aynı', () {
    for (final v in ref['guc'] as List) {
      final [t, d, n, alfa, cift] = v['girdi'] as List;
      final g = tTestGucu(tur: tur(t as String), d: (d as num).toDouble(), n: n as int, alfa: (alfa as num).toDouble(), ciftYonlu: cift as bool);
      expect(g, yakin(v['guc'], 1e-8), reason: '$v');
    }
  });

  test('örneklem büyüklüğü statsmodels çözümünün yukarı yuvarlanmışı', () {
    for (final v in ref['orneklem'] as List) {
      final [t, d, hedef, alfa, cift] = v['girdi'] as List;
      final r = tTestOrneklemBuyuklugu(
          tur: tur(t as String), d: (d as num).toDouble(), guc: (hedef as num).toDouble(), alfa: (alfa as num).toDouble(), ciftYonlu: cift as bool);
      expect(r.n, v['n'], reason: '$v');
      expect(r.guc, greaterThanOrEqualTo(hedef));
    }
  });

  test('etki büyüklükleri', () {
    for (final v in ref['cohen_d'] as List) {
      final [m1, s1, n1, m2, s2, n2] = v['girdi'] as List;
      final r = cohenD((m1 as num).toDouble(), (s1 as num).toDouble(), n1 as int, (m2 as num).toDouble(), (s2 as num).toDouble(), n2 as int);
      expect(r.d, yakin(v['d']));
      expect(r.g.abs(), lessThan(r.d.abs()));
    }
    // ANOVA örneği (anova.json): F(2, 12) = 13,48 → η² = 0,692
    expect(kismiEtaKare(13.478260869565213, 2, 12), closeTo(0.6920, 1e-4));
    // 2×2, χ² = 4,69, n = 30 → V = φ = 0,395
    expect(cramerV(4.6875, 30, 2, 2), closeTo(0.3953, 1e-4));
    expect(etkiYorumu(0.65, kucuk: .2, orta: .5, buyuk: .8), 'orta');
  });

  test('geçersiz girdiler anlaşılır hata verir', () {
    for (final f in <void Function()>[
      () => ortalamaGuvenAraligi(1, 1, 1, .95),
      () => ortalamaGuvenAraligi(1, 1, 5, 95),
      () => oranGuvenAraligi(5, 4, .95),
      () => cohenD(1, 0, 5, 2, 0, 5),
      () => cramerV(3, 20, 1, 3),
      () => tTestGucu(tur: TTestTuru.tekOrneklem, d: .5, n: 1, alfa: .05),
      () => tTestOrneklemBuyuklugu(tur: TTestTuru.bagimsiz, d: 0, guc: .8, alfa: .05),
      () => tTestOrneklemBuyuklugu(tur: TTestTuru.bagimsiz, d: .5, guc: 1, alfa: .05),
    ]) {
      expect(f, throwsFormatException);
    }
  });
}
