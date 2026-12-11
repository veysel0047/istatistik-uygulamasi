/// İstatistiksel Hesaplayıcılar modülünün hesap katmanı: güven aralıkları, etki büyüklükleri,
/// t-testleri için güç ve örneklem büyüklüğü. Saf Dart; doğruluk test/hesap/hesaplayici_test.dart'ta
/// scipy ve statsmodels ile karşılaştırılır.
library;

import 'dart:math' as math;

import 'dagilimlar.dart';
import 'olasilik.dart';

/// Ortalama için t tabanlı güven aralığı: x̄ ± t(1−α/2; n−1) · s/√n.
({double alt, double ust, double hataPayi}) ortalamaGuvenAraligi(double ort, double s, int n, double guven) {
  if (n < 2) throw const FormatException('n en az 2 olmalı');
  if (s < 0) throw const FormatException('Standart sapma negatif olamaz');
  _guvenKontrol(guven);
  final h = TDagilimi(n - 1.0).ters(1 - (1 - guven) / 2) * s / math.sqrt(n);
  return (alt: ort - h, ust: ort + h, hataPayi: h);
}

/// Oran için Wilson skor aralığı; küçük örneklemde ve uç oranlarda Wald aralığından güvenilirdir.
({double alt, double ust, double oran}) oranGuvenAraligi(int basari, int n, double guven) {
  if (n < 1) throw const FormatException('n en az 1 olmalı');
  if (basari < 0 || basari > n) throw const FormatException('Başarı sayısı 0 ile n arasında olmalı');
  _guvenKontrol(guven);
  final z = normalTers(1 - (1 - guven) / 2), p = basari / n, z2 = z * z;
  final payda = 1 + z2 / n;
  final merkez = (p + z2 / (2 * n)) / payda;
  final yari = z * math.sqrt(p * (1 - p) / n + z2 / (4 * n * n)) / payda;
  return (alt: math.max(0, merkez - yari), ust: math.min(1, merkez + yari), oran: p);
}

void _guvenKontrol(double g) {
  if (!(g > 0 && g < 1)) throw const FormatException('Güven düzeyi 0 ile 1 arasında olmalı (ör. 0,95)');
}

/// İki bağımsız grup için Cohen d (birleştirilmiş standart sapmayla) ve küçük örneklem düzeltmeli Hedges g.
({double d, double g}) cohenD(double ort1, double s1, int n1, double ort2, double s2, int n2) {
  if (n1 < 2 || n2 < 2) throw const FormatException('Her grupta en az 2 gözlem olmalı');
  if (s1 < 0 || s2 < 0) throw const FormatException('Standart sapma negatif olamaz');
  final sp = math.sqrt(((n1 - 1) * s1 * s1 + (n2 - 1) * s2 * s2) / (n1 + n2 - 2));
  if (sp == 0) throw const FormatException('İki grubun standart sapması da 0; d tanımsız');
  final d = (ort1 - ort2) / sp;
  // Hedges düzeltmesinin yaygın yaklaşımı: J = 1 − 3 / (4(n1 + n2) − 9).
  return (d: d, g: d * (1 - 3 / (4 * (n1 + n2) - 9)));
}

/// ANOVA çıktısından kısmi η² = F·sd1 / (F·sd1 + sd2). Tek yönlü ANOVA'da η²'ye eşittir.
double kismiEtaKare(double f, double sd1, double sd2) {
  if (f < 0 || sd1 <= 0 || sd2 <= 0) throw const FormatException('F ≥ 0 ve serbestlik dereceleri 0\'dan büyük olmalı');
  return f * sd1 / (f * sd1 + sd2);
}

/// Ki-kare bağımsızlık testinden Cramér V = √(χ² / (n · (min(r, c) − 1))).
double cramerV(double kiKare, int n, int satir, int sutun) {
  if (kiKare < 0 || n < 1) throw const FormatException('χ² ≥ 0 ve n ≥ 1 olmalı');
  if (satir < 2 || sutun < 2) throw const FormatException('Tablo en az 2 × 2 olmalı');
  return math.sqrt(kiKare / (n * (math.min(satir, sutun) - 1)));
}

// ---------- güç analizi ----------

/// Merkezî olmayan t dağılımının birikimli dağılımı P(T ≤ t; sd, δ). Lenth (1989), AS 243.
double nctBdf(double t, double sd, double delta) {
  var tt = t, del = delta;
  final negatif = t < 0;
  if (negatif) {
    tt = -t;
    del = -delta;
  }
  var tnc = 0.0;
  final x = tt * tt / (tt * tt + sd);
  if (x > 0) {
    final lambda = del * del;
    var p = 0.5 * math.exp(-0.5 * lambda);
    var q = math.sqrt(2 / math.pi) * p * del;
    var s = 0.5 - p;
    var a = 0.5;
    final b = 0.5 * sd;
    final rxb = math.pow(1 - x, b).toDouble();
    final albeta = 0.5 * math.log(math.pi) + lnGama(b) - lnGama(0.5 + b);
    var xodd = betaI(a, b, x);
    var godd = 2 * rxb * math.exp(a * math.log(x) - albeta);
    var xeven = 1 - rxb;
    var geven = b * x * rxb;
    tnc = p * xodd + q * xeven;
    for (var en = 1; en <= 2000; en++) {
      a += 1;
      xodd -= godd;
      xeven -= geven;
      godd *= x * (a + b - 1) / a;
      geven *= x * (a + b - 0.5) / (a + 0.5);
      p *= lambda / (2 * en);
      q *= lambda / (2 * en + 1);
      s -= p;
      tnc += p * xodd + q * xeven;
      if (2 * s * (xodd - godd) <= 1e-14) break;
    }
  }
  tnc += normalBdf(-del);
  if (negatif) tnc = 1 - tnc;
  return tnc.clamp(0, 1);
}

enum TTestTuru {
  tekOrneklem('Tek örneklem / eşleştirilmiş'),
  bagimsiz('Bağımsız iki grup (eşit n)');

  final String ad;
  const TTestTuru(this.ad);
}

/// t-testinin gücü. [n]: tek örneklemde gözlem (ya da çift) sayısı, bağımsızda grup başına n.
/// Çift yönlüde iki kuyruğun gücü toplanır (statsmodels ve G*Power ile aynı).
double tTestGucu({required TTestTuru tur, required double d, required int n, required double alfa, bool ciftYonlu = true}) {
  _alfaKontrol(alfa);
  if (n < 2) throw const FormatException('n en az 2 olmalı');
  final (sd, ncp) = switch (tur) {
    TTestTuru.tekOrneklem => (n - 1.0, d * math.sqrt(n)),
    TTestTuru.bagimsiz => (2.0 * n - 2, d * math.sqrt(n / 2)),
  };
  final t = TDagilimi(sd);
  if (!ciftYonlu) return 1 - nctBdf(t.ters(1 - alfa), sd, ncp);
  final kritik = t.ters(1 - alfa / 2);
  return 1 - nctBdf(kritik, sd, ncp) + nctBdf(-kritik, sd, ncp);
}

/// Hedef güce ulaşan en küçük n (tam sayı) ve o n'deki gerçek güç.
({int n, double guc}) tTestOrneklemBuyuklugu(
    {required TTestTuru tur, required double d, required double guc, required double alfa, bool ciftYonlu = true}) {
  _alfaKontrol(alfa);
  if (d == 0) throw const FormatException('Etki büyüklüğü 0 olamaz');
  if (!(guc > alfa && guc < 1)) throw const FormatException('Hedef güç α ile 1 arasında olmalı (ör. 0,80)');
  double g(int n) => tTestGucu(tur: tur, d: d, n: n, alfa: alfa, ciftYonlu: ciftYonlu);
  var lo = 2, hi = 4;
  while (g(hi) < guc) {
    lo = hi;
    hi *= 2;
    if (hi > 10000000) throw const FormatException('Gereken örneklem 10 milyonu aşıyor; etki büyüklüğü çok küçük');
  }
  if (g(lo) >= guc) return (n: lo, guc: g(lo));
  while (hi - lo > 1) {
    final m = (lo + hi) ~/ 2;
    if (g(m) >= guc) {
      hi = m;
    } else {
      lo = m;
    }
  }
  return (n: hi, guc: g(hi));
}

void _alfaKontrol(double a) {
  if (!(a > 0 && a < 1)) throw const FormatException('α 0 ile 1 arasında olmalı (ör. 0,05)');
}

/// Cohen'in kaba ölçütleri (1988); alana göre değişebileceği arayüzde belirtilir.
String etkiYorumu(double deger, {required double kucuk, required double orta, required double buyuk}) {
  final v = deger.abs();
  if (v < kucuk) return 'önemsiz';
  if (v < orta) return 'küçük';
  if (v < buyuk) return 'orta';
  return 'büyük';
}
