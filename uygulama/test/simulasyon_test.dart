import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/simulasyon.dart';

void main() {
  test('kitlelerden çekilen büyük örneğin ortalaması ve varyansı kitleninkine yakın', () {
    for (final k in Kitle.values) {
      final x = orneklem(k, 200000, math.Random(1));
      final o = ozet(x);
      // 200 bin gözlemde ortalamanın standart hatası σ/√N; 5 SH'lik pay.
      expect(o.ortalama, closeTo(k.ortalama, 5 * k.standartSapma / math.sqrt(x.length)), reason: k.ad);
      expect(o.ss * o.ss, closeTo(k.varyans, k.varyans * .03), reason: k.ad);
    }
  });

  test('yoğunluklar 1\'e integre olur', () {
    for (final k in Kitle.values.where((k) => !k.kesikli)) {
      final (lo, hi) = (-50.0, 150.0);
      const n = 200000;
      final h = (hi - lo) / n;
      var t = 0.0;
      for (var i = 0; i < n; i++) {
        t += k.yogunluk(lo + (i + .5) * h) * h;
      }
      expect(t, closeTo(1, 1e-3), reason: k.ad);
    }
    expect(Kitle.bernoulli.yogunluk(0) + Kitle.bernoulli.yogunluk(1), 1);
  });

  test('aynı tohum aynı sonucu verir', () {
    List<double> f() => orneklemDagilimi(Kitle.ustel, 10, 50, Istatistik.ortalama, math.Random(7));
    expect(f(), f());
  });

  test('MLT: örnek ortalamalarının ortalaması μ, standart sapması σ/√n', () {
    for (final k in [Kitle.ustel, Kitle.ikiTepeli]) {
      const n = 25;
      final o = ozet(orneklemDagilimi(k, n, 20000, Istatistik.ortalama, math.Random(3)));
      final se = k.standartSapma / math.sqrt(n);
      expect(o.ortalama, closeTo(k.ortalama, 5 * se / math.sqrt(20000)), reason: k.ad);
      expect(o.ss, closeTo(se, se * .03), reason: k.ad);
    }
  });

  test('örneklem varyansı yansızdır (n − 1 ile)', () {
    final o = ozet(orneklemDagilimi(Kitle.normal, 5, 40000, Istatistik.varyans, math.Random(4)));
    expect(o.ortalama, closeTo(100, 2));
    expect(Istatistik.medyan.hesapla([3, 1, 2, 10]), 2.5);
    expect(Istatistik.medyan.gercek(Kitle.ustel), closeTo(3.4657, 1e-4));
  });

  test('büyük sayılar yasası: yürüyen ortalama μ\'ye yaklaşır', () {
    final y = yuruyenOrtalama(Kitle.duzgun, 50000, math.Random(5));
    expect(y, hasLength(50000));
    expect(y.last, closeTo(5, .05));
  });

  test('güven aralığı kapsamı: normal kitlede ≈ güven düzeyi, çarpık kitlede küçük n\'de altında', () {
    double kapsam(Kitle k, int n) {
      final g = guvenAraliklari(k, n, 20000, .95, math.Random(6));
      return g.where((a) => a.kapsar).length / g.length;
    }

    expect(kapsam(Kitle.normal, 10), closeTo(.95, .006));
    expect(kapsam(Kitle.ustel, 5), lessThan(.93));
    expect(() => guvenAraliklari(Kitle.normal, 1, 10, .95, math.Random()), throwsFormatException);
  });
}
