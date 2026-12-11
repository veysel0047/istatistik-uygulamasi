/// Olasılık Dağılımları modülünün hesap katmanı: yoğunluk, birikimli olasılık ve ters (kantil).
/// Saf Dart; arayüz kodu yok. Doğruluk test/hesap/olasilik_test.dart'ta scipy ile karşılaştırılır.
library;

import 'dart:math' as math;

import 'dagilimlar.dart';

/// Modüldeki dağılımlar ve parametreleri; arayüz formu buradan kurulur.
typedef DagilimTanimi = ({String ad, String baslik, List<({String baslik, double varsayilan})> parametreler});

const List<DagilimTanimi> dagilimKatalogu = [
  (ad: 'normal', baslik: 'Normal', parametreler: [(baslik: 'Ortalama (μ)', varsayilan: 0), (baslik: 'Standart sapma (σ)', varsayilan: 1)]),
  (ad: 't', baslik: 't (Student)', parametreler: [(baslik: 'Serbestlik derecesi', varsayilan: 10)]),
  (ad: 'ki_kare', baslik: 'Ki-kare (χ²)', parametreler: [(baslik: 'Serbestlik derecesi', varsayilan: 5)]),
  (ad: 'f', baslik: 'F', parametreler: [(baslik: 'Pay serbestlik derecesi', varsayilan: 3), (baslik: 'Payda serbestlik derecesi', varsayilan: 20)]),
  (ad: 'binom', baslik: 'Binom', parametreler: [(baslik: 'Deneme sayısı (n)', varsayilan: 10), (baslik: 'Başarı olasılığı (p)', varsayilan: 0.5)]),
  (ad: 'poisson', baslik: 'Poisson', parametreler: [(baslik: 'Ortalama (λ)', varsayilan: 4)]),
  (ad: 'ustel', baslik: 'Üstel', parametreler: [(baslik: 'Oran (λ)', varsayilan: 1)]),
  (ad: 'duzgun', baslik: 'Düzgün', parametreler: [(baslik: 'Alt sınır (a)', varsayilan: 0), (baslik: 'Üst sınır (b)', varsayilan: 1)]),
];

/// Katalogdaki ada ve parametrelere göre dağılımı kurar; geçersiz parametrede [FormatException] mesajı kullanıcıya gösterilir.
Dagilim dagilimOlustur(String ad, List<double> p) {
  void sart(bool kosul, String mesaj) {
    if (!kosul || p.any((v) => !v.isFinite)) throw FormatException(mesaj);
  }

  switch (ad) {
    case 'normal':
      sart(p[1] > 0, 'Standart sapma 0\'dan büyük olmalı');
      return NormalDagilim(p[0], p[1]);
    case 't':
      sart(p[0] > 0, 'Serbestlik derecesi 0\'dan büyük olmalı');
      return TDagilimi(p[0]);
    case 'ki_kare':
      sart(p[0] > 0, 'Serbestlik derecesi 0\'dan büyük olmalı');
      return KiKareDagilimi(p[0]);
    case 'f':
      sart(p[0] > 0 && p[1] > 0, 'Serbestlik dereceleri 0\'dan büyük olmalı');
      return FDagilimi(p[0], p[1]);
    case 'binom':
      sart(p[0] >= 1 && p[0] == p[0].roundToDouble() && p[0] <= 1e7, 'Deneme sayısı 1 ile 10 milyon arasında bir tam sayı olmalı');
      sart(p[1] >= 0 && p[1] <= 1, 'Başarı olasılığı 0 ile 1 arasında olmalı');
      return BinomDagilimi(p[0].toInt(), p[1]);
    case 'poisson':
      sart(p[0] > 0 && p[0] <= 1e6, 'λ 0\'dan büyük (en çok 1 milyon) olmalı');
      return PoissonDagilimi(p[0]);
    case 'ustel':
      sart(p[0] > 0, 'Oran 0\'dan büyük olmalı');
      return UstelDagilim(p[0]);
    case 'duzgun':
      sart(p[0] < p[1], 'Alt sınır üst sınırdan küçük olmalı');
      return DuzgunDagilim(p[0], p[1]);
  }
  throw ArgumentError.value(ad, 'ad');
}
sealed class Dagilim {
  const Dagilim();

  bool get kesikli => false;

  /// Sürekli dağılımda olasılık yoğunluğu, kesikli dağılımda P(X = x).
  double yogunluk(double x);

  /// P(X ≤ x).
  double bdf(double x);

  /// P(X > x); kuyrukta 1 − bdf'den hassas olanlar bunu ezer.
  double ust(double x) => 1 - bdf(x);

  double get ortalama;
  double get varyans;

  /// Grafikte gösterilecek x aralığı.
  (double, double) get aralik;

  /// P(X ≥ x). Kesikli dağılımda x tam sayıya yuvarlanır ve x'in kendisi dahildir.
  double enAz(double x) => kesikli ? (x.ceil() <= 0 ? 1 : ust(x.ceil() - 1.0)) : ust(x);

  /// P(a ≤ X ≤ b).
  double arasi(double a, double b) {
    if (b < a) return 0;
    if (kesikli) return math.max(0, bdf(b) - (a.ceil() <= 0 ? 0 : bdf(a.ceil() - 1.0)));
    return math.max(0, bdf(b) - bdf(a));
  }

  /// Sürekli: P(X ≤ x) = p olan x. Kesikli: P(X ≤ x) ≥ p olan en küçük tam sayı x.
  double ters(double p) {
    if (p <= 0) return aralikAlt;
    if (p >= 1) return double.infinity;
    return kesikli ? _kesikliTers(p) : _surekliTers(p);
  }

  /// Dağılımın tanım kümesinin alt sınırı (bdf'nin 0 olduğu yer).
  double get aralikAlt => double.negativeInfinity;

  double _kesikliTers(double p) {
    var k = math.max(0.0, (ortalama - 10 * math.sqrt(varyans)).floorToDouble());
    while (k > 0 && bdf(k) >= p) {
      k = math.max(0, k - 1 - (k / 2).floorToDouble());
    }
    while (bdf(k) < p) {
      k++;
    }
    return k;
  }

  /// Bisection. p > 0,5 ise üst kuyrukla çözülür: 1 − p küçükken hassasiyet kaybolmasın.
  double _surekliTers(double p) {
    final ustten = p > 0.5;
    double f(double x) => ustten ? (1 - p) - ust(x) : bdf(x) - p; // x ile artar
    var lo = aralikAlt.isFinite ? aralikAlt : -1.0, hi = 1.0;
    while (f(hi) < 0) {
      hi *= 2;
    }
    if (!aralikAlt.isFinite) {
      while (f(lo) > 0) {
        lo *= 2;
      }
    }
    for (var i = 0; i < 200; i++) {
      final m = (lo + hi) / 2;
      if (f(m) < 0) {
        lo = m;
      } else {
        hi = m;
      }
      if (hi - lo <= 1e-15 * math.max(lo.abs(), hi.abs())) break;
    }
    return (lo + hi) / 2;
  }
}

/// x ∈ [aralikAlt, ters(0,9995)] gibi bir çizim aralığı; ağır kuyruklarda grafiği boğmasın diye sınırlanır.
double _ustSinir(Dagilim d, [double p = 0.9995]) => d.ters(p);

class NormalDagilim extends Dagilim {
  final double mu, sigma;
  const NormalDagilim(this.mu, this.sigma);

  @override
  double yogunluk(double x) {
    final z = (x - mu) / sigma;
    return math.exp(-z * z / 2) / (sigma * math.sqrt(2 * math.pi));
  }

  @override
  double bdf(double x) => normalBdf((x - mu) / sigma);
  @override
  double ust(double x) => normalUst((x - mu) / sigma);
  @override
  double ters(double p) => mu + sigma * normalTers(p);
  @override
  double get ortalama => mu;
  @override
  double get varyans => sigma * sigma;
  @override
  (double, double) get aralik => (mu - 4 * sigma, mu + 4 * sigma);
}

class TDagilimi extends Dagilim {
  final double sd;
  const TDagilimi(this.sd);

  @override
  double yogunluk(double x) =>
      math.exp(lnGama((sd + 1) / 2) - lnGama(sd / 2) - 0.5 * math.log(sd * math.pi) -
          (sd + 1) / 2 * math.log(1 + x * x / sd));

  // Merkezde P(|T| < |x|) doğrudan hesaplanır: 1 − (1'e yakın kuyruk) farkı hassasiyeti yok eder.
  double _yarim(double x) => x * x < sd ? 0.5 - 0.5 * betaI(0.5, sd / 2, x * x / (sd + x * x)) : 0.5 * tIkiYonlu(x, sd);

  @override
  double bdf(double x) => x >= 0 ? 1 - _yarim(x) : _yarim(x);
  @override
  double ust(double x) => x >= 0 ? _yarim(x) : 1 - _yarim(x);
  @override
  double get ortalama => sd > 1 ? 0 : double.nan;
  @override
  double get varyans => sd > 2 ? sd / (sd - 2) : (sd > 1 ? double.infinity : double.nan);
  @override
  (double, double) get aralik {
    final s = math.min(_ustSinir(this, 0.998), 10.0);
    return (-s, s);
  }
}

class KiKareDagilimi extends Dagilim {
  final double sd;
  const KiKareDagilimi(this.sd);

  @override
  double yogunluk(double x) {
    if (x < 0) return 0;
    if (x == 0) return sd < 2 ? double.infinity : (sd == 2 ? 0.5 : 0);
    final k = sd / 2;
    return math.exp((k - 1) * math.log(x) - x / 2 - k * math.ln2 - lnGama(k));
  }

  @override
  double bdf(double x) => gamaP(sd / 2, x / 2);
  @override
  double ust(double x) => gamaQ(sd / 2, x / 2);
  @override
  double get aralikAlt => 0;
  @override
  double get ortalama => sd;
  @override
  double get varyans => 2 * sd;
  @override
  (double, double) get aralik => (0, _ustSinir(this));
}

class FDagilimi extends Dagilim {
  final double sd1, sd2;
  const FDagilimi(this.sd1, this.sd2);

  @override
  double yogunluk(double x) {
    if (x < 0) return 0;
    if (x == 0) return sd1 < 2 ? double.infinity : (sd1 == 2 ? 1 : 0);
    final lnB = lnGama(sd1 / 2) + lnGama(sd2 / 2) - lnGama((sd1 + sd2) / 2);
    return math.exp(0.5 * (sd1 * math.log(sd1 * x) + sd2 * math.log(sd2) - (sd1 + sd2) * math.log(sd1 * x + sd2)) - lnB) / x;
  }

  @override
  double bdf(double x) => x <= 0 ? 0 : betaI(sd1 / 2, sd2 / 2, sd1 * x / (sd1 * x + sd2));
  @override
  double ust(double x) => fUst(x, sd1, sd2);
  @override
  double get aralikAlt => 0;
  @override
  double get ortalama => sd2 > 2 ? sd2 / (sd2 - 2) : double.nan;
  @override
  double get varyans => sd2 > 4
      ? 2 * sd2 * sd2 * (sd1 + sd2 - 2) / (sd1 * (sd2 - 2) * (sd2 - 2) * (sd2 - 4))
      : double.nan;
  @override
  (double, double) get aralik => (0, math.min(_ustSinir(this, 0.995), 50.0));
}

class UstelDagilim extends Dagilim {
  final double lambda;
  const UstelDagilim(this.lambda);

  @override
  double yogunluk(double x) => x < 0 ? 0 : lambda * math.exp(-lambda * x);
  @override
  double bdf(double x) => x <= 0 ? 0 : -_expm1(-lambda * x);
  @override
  double ust(double x) => x <= 0 ? 1 : math.exp(-lambda * x);
  @override
  double ters(double p) => p <= 0 ? 0 : (p >= 1 ? double.infinity : -_log1p(-p) / lambda);
  @override
  double get aralikAlt => 0;
  @override
  double get ortalama => 1 / lambda;
  @override
  double get varyans => 1 / (lambda * lambda);
  @override
  (double, double) get aralik => (0, ters(0.999));
}

class DuzgunDagilim extends Dagilim {
  final double a, b;
  const DuzgunDagilim(this.a, this.b);

  @override
  double yogunluk(double x) => x < a || x > b ? 0 : 1 / (b - a);
  @override
  double bdf(double x) => ((x - a) / (b - a)).clamp(0, 1);
  @override
  double ters(double p) => a + p.clamp(0, 1) * (b - a);
  @override
  double get aralikAlt => a;
  @override
  double get ortalama => (a + b) / 2;
  @override
  double get varyans => (b - a) * (b - a) / 12;
  @override
  (double, double) get aralik => (a - (b - a) * 0.1, b + (b - a) * 0.1);
}

class BinomDagilimi extends Dagilim {
  final int n;
  final double p;
  const BinomDagilimi(this.n, this.p);

  @override
  bool get kesikli => true;

  @override
  double yogunluk(double x) {
    final k = x.round();
    if (k != x || k < 0 || k > n) return 0;
    if (p == 0) return k == 0 ? 1 : 0;
    if (p == 1) return k == n ? 1 : 0;
    return math.exp(lnGama(n + 1.0) - lnGama(k + 1.0) - lnGama(n - k + 1.0) + k * math.log(p) + (n - k) * _log1p(-p));
  }

  @override
  double bdf(double x) {
    final k = x.floor();
    if (k < 0) return 0;
    if (k >= n) return 1;
    return betaI(n - k.toDouble(), k + 1.0, 1 - p);
  }

  @override
  double ust(double x) {
    final k = x.floor();
    if (k < 0) return 1;
    if (k >= n) return 0;
    return betaI(k + 1.0, n - k.toDouble(), p);
  }

  @override
  double get aralikAlt => 0;
  @override
  double get ortalama => n * p;
  @override
  double get varyans => n * p * (1 - p);
  @override
  (double, double) get aralik {
    if (n <= 60) return (0, n.toDouble());
    final s = math.sqrt(varyans);
    return (math.max(0, (ortalama - 5 * s).floorToDouble()), math.min(n.toDouble(), (ortalama + 5 * s).ceilToDouble()));
  }
}

class PoissonDagilimi extends Dagilim {
  final double lambda;
  const PoissonDagilimi(this.lambda);

  @override
  bool get kesikli => true;

  @override
  double yogunluk(double x) {
    final k = x.round();
    if (k != x || k < 0) return 0;
    return math.exp(k * math.log(lambda) - lambda - lnGama(k + 1.0));
  }

  @override
  double bdf(double x) => x < 0 ? 0 : gamaQ(x.floor() + 1.0, lambda);
  @override
  double ust(double x) => x < 0 ? 1 : gamaP(x.floor() + 1.0, lambda);
  @override
  double get aralikAlt => 0;
  @override
  double get ortalama => lambda;
  @override
  double get varyans => lambda;
  @override
  (double, double) get aralik {
    final s = math.sqrt(lambda);
    return (math.max(0, (lambda - 5 * s).floorToDouble()), math.max(10, (lambda + 5 * s).ceilToDouble()));
  }
}

// dart:math'ta expm1/log1p yok; küçük argümanda seriyle hassasiyet korunur.
double _expm1(double x) => x.abs() < 1e-5 ? x + x * x / 2 + x * x * x / 6 : math.exp(x) - 1;
double _log1p(double x) => x.abs() < 1e-4 ? x - x * x / 2 + x * x * x / 3 : math.log(1 + x);
