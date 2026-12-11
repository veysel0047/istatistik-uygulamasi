/// Simülasyon Laboratuvarı'nın hesapları: bilinen bir kitleden tekrar tekrar örnek çekip
/// örnekleme dağılımını, büyük sayılar yasasını ve güven aralığı kapsamını gösterir.
/// Hepsi bir [math.Random] alır; aynı tohumla aynı sonuç çıkar (testler ve "yeniden çalıştır" için).
library;

import 'dart:math' as math;

import 'olasilik.dart' show TDagilimi;

/// Örneklerin çekildiği, parametreleri bilinen kitle.
enum Kitle {
  normal('Normal (μ = 50, σ = 10)', 50, 100),
  duzgun('Düzgün [0, 10]', 5, 100 / 12),
  ustel('Üstel (sağa çarpık, ortalama 5)', 5, 25),
  ikiTepeli('İki tepeli (30 ve 70 çevresinde)', 50, 425),
  bernoulli('Bernoulli (p = 0,3)', .3, .21);

  final String ad;
  final double ortalama, varyans;
  const Kitle(this.ad, this.ortalama, this.varyans);

  double get standartSapma => math.sqrt(varyans);
  bool get kesikli => this == bernoulli;

  /// Grafik için x aralığı.
  (double, double) get aralik => switch (this) {
        normal => (15, 85),
        duzgun => (-1, 11),
        ustel => (0, 30),
        ikiTepeli => (10, 90),
        bernoulli => (-.5, 1.5),
      };

  double cek(math.Random r) => switch (this) {
        normal => 50 + 10 * _normal(r),
        duzgun => 10 * r.nextDouble(),
        // 1 − U ∈ (0, 1]: ln(0) olmasın.
        ustel => -5 * math.log(1 - r.nextDouble()),
        ikiTepeli => (r.nextBool() ? 30 : 70) + 5 * _normal(r),
        bernoulli => r.nextDouble() < .3 ? 1 : 0,
      };

  /// Olasılık yoğunluğu (Bernoulli'de olasılık kütlesi).
  double yogunluk(double x) => switch (this) {
        normal => _phi((x - 50) / 10) / 10,
        duzgun => x >= 0 && x <= 10 ? .1 : 0,
        ustel => x < 0 ? 0 : math.exp(-x / 5) / 5,
        ikiTepeli => .5 * _phi((x - 30) / 5) / 5 + .5 * _phi((x - 70) / 5) / 5,
        bernoulli => x == 1 ? .3 : (x == 0 ? .7 : 0),
      };
}

double _phi(double z) => math.exp(-z * z / 2) / math.sqrt(2 * math.pi);

/// Box–Muller ile standart normal.
double _normal(math.Random r) {
  final u = 1 - r.nextDouble(); // (0, 1]
  return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * r.nextDouble());
}

enum Istatistik {
  ortalama('Ortalama'),
  medyan('Medyan'),
  varyans('Varyans (s²)');

  final String ad;
  const Istatistik(this.ad);

  double hesapla(List<double> x) => switch (this) {
        ortalama => x.reduce((a, b) => a + b) / x.length,
        medyan => _medyan(x),
        varyans => _varyans(x),
      };

  /// Kitledeki gerçek değer (medyanda yalnız simetrik kitleler için bilinir).
  double? gercek(Kitle k) => switch (this) {
        ortalama => k.ortalama,
        varyans => k.varyans,
        medyan => switch (k) {
            Kitle.normal || Kitle.duzgun || Kitle.ikiTepeli => k.ortalama,
            Kitle.ustel => 5 * math.ln2,
            Kitle.bernoulli => 0,
          },
      };
}

double _medyan(List<double> x) {
  final s = [...x]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

double _varyans(List<double> x) {
  final o = x.reduce((a, b) => a + b) / x.length;
  return x.map((v) => (v - o) * (v - o)).reduce((a, b) => a + b) / (x.length - 1);
}

List<double> orneklem(Kitle k, int n, math.Random r) => [for (var i = 0; i < n; i++) k.cek(r)];

/// [tekrar] kez n'lik örnek çekip her birinde [istatistik]'i hesaplar.
List<double> orneklemDagilimi(Kitle k, int n, int tekrar, Istatistik istatistik, math.Random r) {
  if (n < (istatistik == Istatistik.varyans ? 2 : 1)) throw const FormatException('n çok küçük');
  return [for (var i = 0; i < tekrar; i++) istatistik.hesapla(orneklem(k, n, r))];
}

/// Değerlerin ortalaması ve standart sapması (simülasyonun "gözlenen" standart hatası).
({double ortalama, double ss}) ozet(List<double> x) {
  final o = x.reduce((a, b) => a + b) / x.length;
  return (ortalama: o, ss: x.length > 1 ? math.sqrt(_varyans(x)) : 0);
}

/// Büyük sayılar yasası: 1., 2., …, N. gözleme kadarki ortalamalar.
List<double> yuruyenOrtalama(Kitle k, int adet, math.Random r) {
  var toplam = 0.0;
  return [
    for (var i = 1; i <= adet; i++) (toplam += k.cek(r)) / i,
  ];
}

/// [tekrar] örneğin her biri için t tabanlı güven aralığı ve gerçek ortalamayı kapsayıp kapsamadığı.
List<({double alt, double ust, bool kapsar})> guvenAraliklari(Kitle k, int n, int tekrar, double guven, math.Random r) {
  if (n < 2) throw const FormatException('n en az 2 olmalı');
  // Kritik değer her örnekte aynı: bir kez hesaplanır (x̄ ± t · s/√n).
  final t = TDagilimi(n - 1.0).ters(1 - (1 - guven) / 2);
  final sonuc = <({double alt, double ust, bool kapsar})>[];
  for (var i = 0; i < tekrar; i++) {
    final x = orneklem(k, n, r);
    final o = x.reduce((a, b) => a + b) / n, h = t * math.sqrt(_varyans(x) / n);
    sonuc.add((alt: o - h, ust: o + h, kapsar: o - h <= k.ortalama && k.ortalama <= o + h));
  }
  return sonuc;
}

/// Normal yaklaşımın yoğunluğu: N(μ, σ²) — MLT eğrisi için.
double normalYogunluk(double x, double mu, double sigma) => _phi((x - mu) / sigma) / sigma;
