/// Olasılık dağılımları ve gerektirdikleri özel fonksiyonlar. Saf Dart; arayüz kodu yok.
///
/// Kaynaklar: Lanczos (g=7) log-gama; tamamlanmamış beta ve gama için Numerical Recipes'in
/// sürekli kesir / seri yöntemleri (Lentz); ters normal için Acklam + bir Halley adımı.
/// Doğruluk, test/hesap_test.dart'ta scipy değerleriyle karşılaştırılır.
library;

import 'dart:math' as math;

const _eps = 1e-16;
const _cokKucuk = 1e-300;
const _azamiAdim = 100000;

const _lanczos = [
  0.99999999999980993,
  676.5203681218851,
  -1259.1392167224028,
  771.32342877765313,
  -176.61502916214059,
  12.507343278686905,
  -0.13857109526572012,
  9.9843695780195716e-6,
  1.5056327351493116e-7,
];

/// ln Γ(x), x > 0.
double lnGama(double x) {
  if (x < 0.5) return math.log(math.pi / math.sin(math.pi * x)) - lnGama(1 - x);
  x -= 1;
  var a = _lanczos[0];
  final t = x + 7.5;
  for (var i = 1; i < 9; i++) {
    a += _lanczos[i] / (x + i);
  }
  return 0.5 * math.log(2 * math.pi) + (x + 0.5) * math.log(t) - t + math.log(a);
}

// ---------- tamamlanmamış beta ----------

double _betaKesir(double a, double b, double x) {
  final qab = a + b, qap = a + 1, qam = a - 1;
  var c = 1.0;
  var d = 1 - qab * x / qap;
  if (d.abs() < _cokKucuk) d = _cokKucuk;
  d = 1 / d;
  var h = d;
  for (var m = 1; m <= _azamiAdim; m++) {
    final m2 = 2 * m;
    var aa = m * (b - m) * x / ((qam + m2) * (a + m2));
    d = 1 + aa * d;
    if (d.abs() < _cokKucuk) d = _cokKucuk;
    c = 1 + aa / c;
    if (c.abs() < _cokKucuk) c = _cokKucuk;
    d = 1 / d;
    h *= d * c;
    aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2));
    d = 1 + aa * d;
    if (d.abs() < _cokKucuk) d = _cokKucuk;
    c = 1 + aa / c;
    if (c.abs() < _cokKucuk) c = _cokKucuk;
    d = 1 / d;
    final del = d * c;
    h *= del;
    if ((del - 1).abs() < _eps) break;
  }
  return h;
}

/// Düzenlenmiş tamamlanmamış beta I_x(a, b).
double betaI(double a, double b, double x) {
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  final on = math.exp(lnGama(a + b) - lnGama(a) - lnGama(b) + a * math.log(x) + b * math.log(1 - x));
  // Kesir, x < (a+1)/(a+b+2) iken hızlı yakınsar; öbür yanda simetriyle hesaplanır.
  if (x < (a + 1) / (a + b + 2)) return on * _betaKesir(a, b, x) / a;
  return 1 - on * _betaKesir(b, a, 1 - x) / b;
}

// ---------- tamamlanmamış gama ----------

/// Düzenlenmiş alt tamamlanmamış gama P(a, x).
double gamaP(double a, double x) {
  if (x <= 0) return 0;
  return x < a + 1 ? _gamaSeri(a, x) : 1 - _gamaKesir(a, x);
}

/// Düzenlenmiş üst tamamlanmamış gama Q(a, x) = 1 - P(a, x); küçük kuyruklarda hassas.
double gamaQ(double a, double x) {
  if (x <= 0) return 1;
  return x < a + 1 ? 1 - _gamaSeri(a, x) : _gamaKesir(a, x);
}

double _gamaSeri(double a, double x) {
  var ap = a, del = 1 / a, toplam = del;
  for (var n = 0; n < _azamiAdim; n++) {
    ap += 1;
    del *= x / ap;
    toplam += del;
    if (del.abs() < toplam.abs() * _eps) break;
  }
  return toplam * math.exp(-x + a * math.log(x) - lnGama(a));
}

double _gamaKesir(double a, double x) {
  var b = x + 1 - a, c = 1 / _cokKucuk, d = 1 / b, h = d;
  for (var i = 1; i <= _azamiAdim; i++) {
    final an = -i * (i - a);
    b += 2;
    d = an * d + b;
    if (d.abs() < _cokKucuk) d = _cokKucuk;
    c = b + an / c;
    if (c.abs() < _cokKucuk) c = _cokKucuk;
    d = 1 / d;
    final del = d * c;
    h *= del;
    if ((del - 1).abs() < _eps) break;
  }
  return math.exp(-x + a * math.log(x) - lnGama(a)) * h;
}

// ---------- dağılımlar ----------

/// Standart normal birikimli dağılım Φ(z).
double normalBdf(double z) {
  final q = 0.5 * gamaQ(0.5, z * z / 2); // = P(Z > |z|)
  return z < 0 ? q : 1 - q;
}

/// P(Z > z): büyük z'de 1 - Φ'den daha hassas.
double normalUst(double z) => z >= 0 ? 0.5 * gamaQ(0.5, z * z / 2) : 1 - 0.5 * gamaQ(0.5, z * z / 2);

/// Ters standart normal: Φ⁻¹(p), 0 < p < 1.
double normalTers(double p) {
  if (p <= 0) return double.negativeInfinity;
  if (p >= 1) return double.infinity;
  const a = [-3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02, 1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00];
  const b = [-5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02, 6.680131188771972e+01, -1.328068155288572e+01];
  const c = [-7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00, -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00];
  const d = [7.784695709041462e-03, 3.224671290700398e-01, 2.445134137142996e+00, 3.754408661907416e+00];
  const alt = 0.02425;
  double x;
  if (p < alt) {
    final q = math.sqrt(-2 * math.log(p));
    x = (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
  } else if (p <= 1 - alt) {
    final q = p - 0.5, r = q * q;
    x = (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q /
        (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1);
  } else {
    final q = math.sqrt(-2 * math.log(1 - p));
    x = -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
  }
  // Acklam ~1e-9 doğrulukta; bir Halley adımı makine hassasiyetine yaklaştırır.
  final e = normalBdf(x) - p;
  final u = e * math.sqrt(2 * math.pi) * math.exp(x * x / 2);
  return x - u / (1 + x * u / 2);
}

/// Student t için iki yönlü p: P(|T| > |t|), sd serbestlik derecesi (tam sayı olmayabilir).
double tIkiYonlu(double t, double sd) {
  if (t.isNaN) return double.nan;
  return betaI(sd / 2, 0.5, sd / (sd + t * t));
}

/// P(F > f), sd1 pay, sd2 payda serbestlik derecesi.
double fUst(double f, double sd1, double sd2) {
  if (f.isNaN) return double.nan;
  if (f <= 0) return 1;
  return betaI(sd2 / 2, sd1 / 2, sd2 / (sd2 + sd1 * f));
}

/// P(χ² > x), k serbestlik derecesi.
double kiKareUst(double x, double k) => gamaQ(k / 2, x / 2);
