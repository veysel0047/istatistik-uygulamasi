/// Sunucudaki 12 analizin (sunucu/app/analizler.py) saf Dart karşılığı: veri telefondan çıkmaz.
///
/// Girdi ve çıktı biçimi sunucuyla birebir aynıdır; sonuç ekranı ikisini ayırt etmez.
/// Doğruluk, test/hesap/referans.json'daki scipy/statsmodels sonuçlarıyla karşılaştırılır.
library;

import 'dart:math' as math;

import 'dagilimlar.dart';
import 'olasilik.dart' show TDagilimi;

/// Kullanıcıya gösterilecek, anlaşılır hata.
class AnalizHatasi implements Exception {
  final String mesaj;
  const AnalizHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}

typedef Veri = Map<String, List<dynamic>>;

const _sutun = {'ad': 'sutun', 'tur': 'sutun', 'baslik': 'Sütun'};

/// Anlamlılık düzeyi; yalnız telefondaki hesapta var (sunucu her zaman 0.05 kullanır).
const _alfa = {'ad': 'alfa', 'tur': 'alfa', 'baslik': 'Anlamlılık düzeyi (α)'};
const alfaSecenekleri = [0.01, 0.05, 0.1];

/// Analiz tanımları; sunucunun /analizler yanıtıyla aynı biçimde.
const List<Map<String, dynamic>> yerelKatalog = [
  {
    'ad': 'tanimlayici', 'kategori': 'Betimsel', 'baslik': 'Tanımlayıcı istatistik',
    'aciklama': 'Ortalama, medyan, standart sapma, çeyrekler, min/maks.',
    'parametreler': [{'ad': 'sutunlar', 'tur': 'sutunlar', 'baslik': 'Sütunlar'}],
  },
  {
    'ad': 'normallik', 'kategori': 'Betimsel', 'baslik': 'Normallik testi (Shapiro-Wilk)',
    'aciklama': 'Verinin normal dağılıp dağılmadığını test eder.',
    'parametreler': [_sutun, _alfa],
  },
  {
    'ad': 't_tek', 'kategori': 'Hipotez testleri', 'baslik': 'Tek örneklem t-testi',
    'aciklama': 'Ortalamanın belirli bir değerden farklı olup olmadığını test eder.',
    'parametreler': [_sutun, {'ad': 'mu', 'tur': 'sayi', 'baslik': 'Karşılaştırma değeri (μ)'}, _alfa],
  },
  {
    'ad': 't_bagimsiz', 'kategori': 'Hipotez testleri', 'baslik': 'Bağımsız iki örneklem t-testi',
    'aciklama': 'İki grubun ortalamalarını karşılaştırır (Welch).',
    'parametreler': [
      {'ad': 'sutun1', 'tur': 'sutun', 'baslik': '1. grup'},
      {'ad': 'sutun2', 'tur': 'sutun', 'baslik': '2. grup'},
      _alfa,
    ],
  },
  {
    'ad': 't_eslestirilmis', 'kategori': 'Hipotez testleri', 'baslik': 'Eşleştirilmiş t-testi',
    'aciklama': 'Aynı kişilerin önce/sonra ölçümlerini karşılaştırır.',
    'parametreler': [
      {'ad': 'sutun1', 'tur': 'sutun', 'baslik': 'Önce'},
      {'ad': 'sutun2', 'tur': 'sutun', 'baslik': 'Sonra'},
      _alfa,
    ],
  },
  {
    'ad': 'anova', 'kategori': 'Hipotez testleri', 'baslik': 'Tek yönlü ANOVA',
    'aciklama': 'İkiden fazla grubun ortalamalarını karşılaştırır.',
    'parametreler': [{'ad': 'sutunlar', 'tur': 'sutunlar', 'baslik': 'Gruplar (her sütun bir grup)'}, _alfa],
  },
  {
    'ad': 'ki_kare', 'kategori': 'Hipotez testleri', 'baslik': 'Ki-kare bağımsızlık testi',
    'aciklama': 'İki kategorik değişkenin ilişkili olup olmadığını test eder.',
    'parametreler': [
      {'ad': 'sutun1', 'tur': 'sutun', 'baslik': '1. değişken'},
      {'ad': 'sutun2', 'tur': 'sutun', 'baslik': '2. değişken'},
      _alfa,
    ],
  },
  {
    'ad': 'korelasyon', 'kategori': 'İlişki ve regresyon', 'baslik': 'Korelasyon',
    'aciklama': 'İki değişken arasındaki doğrusal (Pearson) veya sıra (Spearman) ilişkisi.',
    'parametreler': [
      {'ad': 'x', 'tur': 'sutun', 'baslik': 'X'},
      {'ad': 'y', 'tur': 'sutun', 'baslik': 'Y'},
      {'ad': 'yontem', 'tur': 'secim', 'baslik': 'Yöntem', 'secenekler': ['pearson', 'spearman']},
      _alfa,
    ],
  },
  {
    'ad': 'regresyon', 'kategori': 'İlişki ve regresyon', 'baslik': 'Doğrusal regresyon',
    'aciklama': 'Bir bağımlı değişkeni bir veya daha fazla bağımsız değişkenle açıklar (EKK).',
    'parametreler': [
      {'ad': 'y', 'tur': 'sutun', 'baslik': 'Bağımlı (Y)'},
      {'ad': 'x', 'tur': 'sutunlar', 'baslik': 'Bağımsız (X)'},
      _alfa,
    ],
  },
  {
    'ad': 'histogram', 'kategori': 'Grafikler', 'baslik': 'Histogram', 'aciklama': 'Değerlerin dağılımını gösterir.',
    'parametreler': [_sutun, {'ad': 'kutu_sayisi', 'tur': 'sayi', 'baslik': 'Aralık sayısı'}],
  },
  {
    'ad': 'kutu', 'kategori': 'Grafikler', 'baslik': 'Kutu grafiği', 'aciklama': 'Medyan, çeyrekler ve aykırı değerleri gösterir.',
    'parametreler': [{'ad': 'sutunlar', 'tur': 'sutunlar', 'baslik': 'Sütunlar'}],
  },
  {
    'ad': 'sacilim', 'kategori': 'Grafikler', 'baslik': 'Saçılım grafiği',
    'aciklama': 'İki değişkeni noktalar ve regresyon doğrusuyla gösterir.',
    'parametreler': [{'ad': 'x', 'tur': 'sutun', 'baslik': 'X'}, {'ad': 'y', 'tur': 'sutun', 'baslik': 'Y'}],
  },
];

/// Analizi telefonda çalıştırır. Sunucunun `sonuc` alanıyla aynı haritayı döner.
Map<String, dynamic> hesapla(String ad, Veri veri, Map<String, dynamic> p) {
  List<String> liste(String k) => (p[k] as List).cast<String>();
  final a = ((p['alfa'] ?? 0.05) as num).toDouble();
  return switch (ad) {
    'tanimlayici' => _tanimlayici(veri, liste('sutunlar')),
    'normallik' => _normallik(veri, p['sutun'] as String, a),
    't_tek' => _tTek(veri, p['sutun'] as String, (p['mu'] as num).toDouble(), a),
    't_bagimsiz' => _tBagimsiz(veri, p['sutun1'] as String, p['sutun2'] as String, a),
    't_eslestirilmis' => _tEslestirilmis(veri, p['sutun1'] as String, p['sutun2'] as String, a),
    'anova' => _anova(veri, liste('sutunlar'), a),
    'ki_kare' => _kiKare(veri, p['sutun1'] as String, p['sutun2'] as String, a),
    'korelasyon' => _korelasyon(veri, p['x'] as String, p['y'] as String, (p['yontem'] ?? 'pearson') as String, a),
    'regresyon' => _regresyon(veri, p['y'] as String, liste('x'), a),
    'histogram' => _histogram(veri, p['sutun'] as String, ((p['kutu_sayisi'] ?? 10) as num).toInt()),
    'kutu' => _kutu(veri, liste('sutunlar')),
    'sacilim' => _sacilim(veri, p['x'] as String, p['y'] as String),
    _ => throw AnalizHatasi('Bilinmeyen analiz: $ad'),
  };
}

// ---------- yardımcılar ----------

/// pandas.to_numeric(errors="coerce") gibi: sayıya çevrilemeyen değer null olur.
double? sayiya(Object? v) {
  final d = switch (v) {
    num n => n.toDouble(),
    String s => double.tryParse(s.trim()),
    _ => null,
  };
  return d == null || d.isNaN ? null : d;
}

List<double> _sayisal(Veri veri, String sutun) {
  final ham = veri[sutun];
  if (ham == null) throw AnalizHatasi("'$sutun' sütunu bulunamadı");
  final x = [for (final v in ham) ?sayiya(v)];
  if (x.length < 2) throw AnalizHatasi("'$sutun' sütununda en az 2 sayısal değer olmalı");
  return x;
}

/// Sütunları satır satır eşleştirir, eksik satırları atar (sunucudaki `_cerceve`).
List<List<Object>> _cerceve(Veri veri, List<String> sutunlar,
    {required int enAz, required String yetersiz, bool sayisal = true}) {
  for (final s in sutunlar) {
    if (!veri.containsKey(s)) throw AnalizHatasi("'$s' sütunu bulunamadı");
  }
  final uzunluk = {for (final s in sutunlar) s: veri[s]!.length};
  if (uzunluk.values.toSet().length > 1) {
    throw AnalizHatasi('Sütunlardaki değer sayıları eşit olmalı (${uzunluk.entries.map((e) => '${e.key}: ${e.value}').join(', ')})');
  }
  final satirlar = <List<Object>>[];
  for (var i = 0; i < uzunluk.values.first; i++) {
    final satir = <Object>[];
    for (final s in sutunlar) {
      final v = veri[s]![i];
      final d = sayisal ? sayiya(v) : (v is double && v.isNaN ? null : v);
      if (d == null) break;
      satir.add(d);
    }
    if (satir.length == sutunlar.length) satirlar.add(satir);
  }
  if (satirlar.length < enAz) throw AnalizHatasi(yetersiz);
  return satirlar;
}

List<double> _kolon(List<List<Object>> df, int i) => [for (final s in df) s[i] as double];

/// 10 anlamlı basamak; NaN ve sonsuz null olur (sunucudaki `_f`).
double? _f(double x) => x.isNaN || x.isInfinite ? null : double.parse(x.toStringAsPrecision(10));

String _yorum(double p, double alfa) {
  final pMetin = p < 0.0001 ? 'p < 0.0001' : 'p = ${p.isNaN ? 'nan' : p.toStringAsFixed(4)}';
  return p < alfa
      ? '$pMetin (α = $alfa): fark/ilişki istatistiksel olarak anlamlı.'
      : '$pMetin (α = $alfa): istatistiksel olarak anlamlı değil.';
}

bool _sabitMi(List<double> x) => x.every((v) => v == x.first);

void _sabitDegil(List<double> x, String sutun, String ne) {
  if (_sabitMi(x)) throw AnalizHatasi("'$sutun' sütunundaki değerlerin hepsi aynı; $ne hesaplanamaz");
}

double _toplam(Iterable<double> x) => x.fold(0.0, (a, b) => a + b);
double _ort(List<double> x) => _toplam(x) / x.length;

double _varyans(List<double> x, [int ddof = 1]) {
  final m = _ort(x);
  return _toplam(x.map((v) => (v - m) * (v - m))) / (x.length - ddof);
}

/// numpy.percentile (yöntem "linear"), sıralı dizi üzerinde.
double yuzdelik(List<double> sirali, double q) {
  final konum = (sirali.length - 1) * q / 100;
  final i = konum.floor();
  final t = konum - i;
  if (i + 1 >= sirali.length) return sirali.last;
  final a = sirali[i], b = sirali[i + 1], fark = b - a;
  // numpy'nin _lerp'i: t ≥ 0.5 iken üst uçtan geriye hesaplar.
  return t >= 0.5 ? b - fark * (1 - t) : a + fark * t;
}

List<double> _sirala(List<double> x) => [...x]..sort();

/// Ortalama sıra numaraları (scipy.stats.rankdata, "average").
List<double> _siralar(List<double> x) {
  final idx = List.generate(x.length, (i) => i)..sort((a, b) => x[a].compareTo(x[b]));
  final r = List<double>.filled(x.length, 0);
  var i = 0;
  while (i < idx.length) {
    var j = i;
    while (j + 1 < idx.length && x[idx[j + 1]] == x[idx[i]]) {
      j++;
    }
    for (var k = i; k <= j; k++) {
      r[idx[k]] = (i + j) / 2 + 1;
    }
    i = j + 1;
  }
  return r;
}

double _pearsonR(List<double> x, List<double> y) {
  final mx = _ort(x), my = _ort(y);
  var sxy = 0.0, sxx = 0.0, syy = 0.0;
  for (var i = 0; i < x.length; i++) {
    final dx = x[i] - mx, dy = y[i] - my;
    sxy += dx * dy;
    sxx += dx * dx;
    syy += dy * dy;
  }
  return (sxy / math.sqrt(sxx * syy)).clamp(-1.0, 1.0);
}

// ---------- tanımlayıcı ----------

Map<String, dynamic> _tanimlayici(Veri veri, List<String> sutunlar) => {
      'tablo': [
        for (final s in sutunlar) _ozet(s, _sayisal(veri, s)),
      ],
    };

Map<String, dynamic> _ozet(String s, List<double> x) {
  final sirali = _sirala(x);
  final n = x.length, m = _ort(x);
  double moment(int k) => _toplam(x.map((v) => math.pow(v - m, k).toDouble())) / n;
  final m2 = moment(2);
  // scipy: varyans ortalamaya göre ihmal edilebilecek kadar küçükse çarpıklık/basıklık tanımsız.
  final sabit = m2 <= math.pow(2.220446049250313e-16 * m, 2);
  return {
    'sutun': s,
    'n': n,
    'ortalama': _f(m),
    'medyan': _f(yuzdelik(sirali, 50)),
    'std_sapma': _f(math.sqrt(_varyans(x))),
    'varyans': _f(_varyans(x)),
    'min': _f(sirali.first),
    'q1': _f(yuzdelik(sirali, 25)),
    'q3': _f(yuzdelik(sirali, 75)),
    'maks': _f(sirali.last),
    // SPSS ve Excel'in örneklem düzeltmeli G1 / G2'si (n < 3 / n < 4 için tanımsız)
    'carpiklik': n < 3 ? null : _f(sabit ? double.nan : moment(3) / math.pow(m2, 1.5) * math.sqrt(n * (n - 1.0)) / (n - 2)),
    'basiklik': n < 4
        ? null
        : _f(sabit ? double.nan : ((n + 1) * (moment(4) / (m2 * m2) - 3) + 6) * (n - 1) / ((n - 2) * (n - 3))),
  };
}

// ---------- hipotez testleri ----------

Map<String, dynamic> _normallik(Veri veri, String sutun, double alfa) {
  final x = _sayisal(veri, sutun);
  if (x.length < 3) throw const AnalizHatasi('Shapiro-Wilk için en az 3 değer gerekli');
  final (w, p) = shapiroWilk(x);
  return {
    'W': _f(w),
    'p': _f(p),
    'n': x.length,
    'yorum': p < alfa ? 'Normal dağılmıyor (p < $alfa).' : 'Normal dağılım varsayımı reddedilmedi.',
    if (x.length > 5000)
      'uyari': 'n > 5000: Shapiro-Wilk p değeri bu büyüklükte yaklaşıktır ve çok küçük sapmalar '
          'bile anlamlı çıkar; Q-Q grafiği ve çarpıklık/basıklıkla birlikte değerlendir.',
  };
}

/// Shapiro-Wilk W ve p (Royston 1995; scipy 1.18'in `_swilk` uygulamasıyla aynı adımlar).
(double, double) shapiroWilk(List<double> veri) {
  final n = veri.length;
  final y = _sirala(veri);
  final orta = y[n ~/ 2];
  for (var i = 0; i < n; i++) {
    y[i] -= orta; // sayısal kararlılık için; W'yi değiştirmez
  }
  double wHesapla(List<double> a) {
    var ay = 0.0;
    for (var i = 0; i < n; i++) {
      ay += a[i] * y[i];
    }
    final my = _ort(y);
    return ay * ay / _toplam(y.map((v) => (v - my) * (v - my)));
  }

  if (n == 3) {
    final c = math.sqrt(2) / 2;
    final w = wHesapla([-c, 0, c]).clamp(0.75, 1.0);
    return (w, (1 - 6 / math.pi * math.acos(math.sqrt(w))).clamp(0.0, 1.0));
  }
  final m = [for (var i = 1; i <= n; i++) normalTers((i - 3 / 8) / (n + 1 / 4))];
  final u = 1 / math.sqrt(n.toDouble());
  final mTm = _toplam(m.map((v) => v * v));
  final cn = m[n - 1] / math.sqrt(mTm), cnm1 = m[n - 2] / math.sqrt(mTm);
  double ust(int k) => math.pow(u, k).toDouble();
  final an = cn + 0.221157 * u - 0.147981 * ust(2) - 2.071190 * ust(3) + 4.434685 * ust(4) - 2.706056 * ust(5);
  final anm1 = cnm1 + 0.042981 * u - 0.293762 * ust(2) - 1.752461 * ust(3) + 5.682633 * ust(4) - 3.582633 * ust(5);
  final mn = m[n - 1], mnm1 = m[n - 2];
  final phi = n <= 5
      ? (mTm - 2 * mn * mn) / (1 - 2 * an * an)
      : (mTm - 2 * mn * mn - 2 * mnm1 * mnm1) / (1 - 2 * an * an - 2 * anm1 * anm1);
  final a = [for (final v in m) v / math.sqrt(phi)];
  if (n > 5) {
    a[n - 2] = anm1;
    a[1] = -anm1;
  }
  a[n - 1] = an;
  a[0] = -an;
  final w = wHesapla(a);

  double mu, sigma, gW;
  if (n <= 11) {
    final k = n.toDouble();
    final gamma = -2.273 + 0.459 * k;
    mu = 0.5440 - 0.39978 * k + 0.025054 * k * k - 0.0006714 * k * k * k;
    sigma = math.exp(1.3822 - 0.77857 * k + 0.062767 * k * k - 0.0020322 * k * k * k);
    gW = -math.log(gamma - math.log(1 - w));
  } else {
    final k = math.log(n);
    mu = -1.5861 - 0.31082 * k - 0.083751 * k * k + 0.0038915 * k * k * k;
    sigma = math.exp(-0.4803 - 0.082676 * k + 0.0030302 * k * k);
    gW = math.log(1 - w);
  }
  return (w, normalUst((gW - mu) / sigma));
}

Map<String, dynamic> _tTekHesap(List<double> x, double mu) {
  final n = x.length, m = _ort(x);
  final t = (m - mu) / math.sqrt(_varyans(x) / n);
  return {'t': t, 'p': tIkiYonlu(t, n - 1.0), 'ortalama': m};
}

Map<String, dynamic> _tTek(Veri veri, String sutun, double mu, double alfa) {
  final x = _sayisal(veri, sutun);
  _sabitDegil(x, sutun, 't-testi');
  final r = _tTekHesap(x, mu);
  final p = r['p'] as double;
  return {
    't': _f(r['t'] as double),
    'sd': x.length - 1,
    'p': _f(p),
    'ortalama': _f(r['ortalama'] as double),
    'cohen_d': _f((_ort(x) - mu) / math.sqrt(_varyans(x))),
    'yorum': _yorum(p, alfa),
  };
}

Map<String, dynamic> _tBagimsiz(Veri veri, String sutun1, String sutun2, double alfa) {
  final a = _sayisal(veri, sutun1), b = _sayisal(veri, sutun2);
  if (_sabitMi(a) && _sabitMi(b)) {
    throw const AnalizHatasi('İki gruptaki değerlerin hepsi aynı (varyans 0); t-testi hesaplanamaz');
  }
  final va = _varyans(a) / a.length, vb = _varyans(b) / b.length;
  final t = (_ort(a) - _ort(b)) / math.sqrt(va + vb);
  // Welch–Satterthwaite serbestlik derecesi
  final sd = (va + vb) * (va + vb) / (va * va / (a.length - 1) + vb * vb / (b.length - 1));
  final p = tIkiYonlu(t, sd);
  final na = a.length, nb = b.length;
  final sp = math.sqrt(((na - 1) * _varyans(a) + (nb - 1) * _varyans(b)) / (na + nb - 2));
  return {
    't': _f(t),
    'sd': _f(sd),
    'p': _f(p),
    'ortalama1': _f(_ort(a)),
    'ortalama2': _f(_ort(b)),
    'cohen_d': _f((_ort(a) - _ort(b)) / sp),
    'yorum': _yorum(p, alfa),
  };
}

Map<String, dynamic> _tEslestirilmis(Veri veri, String sutun1, String sutun2, double alfa) {
  final df = _cerceve(veri, [sutun1, sutun2], enAz: 2, yetersiz: 'En az 2 eksiksiz eşleştirilmiş satır gerekli');
  final d = [for (final s in df) (s[0] as double) - (s[1] as double)];
  if (_sabitMi(d)) throw const AnalizHatasi('Bütün farklar aynı (farkların varyansı 0); t-testi hesaplanamaz');
  final r = _tTekHesap(d, 0);
  final p = r['p'] as double;
  return {
    't': _f(r['t'] as double),
    'sd': d.length - 1,
    'p': _f(p),
    'ortalama_fark': _f(_ort(d)),
    'cohen_dz': _f(_ort(d) / math.sqrt(_varyans(d))),
    'yorum': _yorum(p, alfa),
  };
}

Map<String, dynamic> _anova(Veri veri, List<String> sutunlar, double alfa) {
  if (sutunlar.length < 2) throw const AnalizHatasi('ANOVA için en az 2 grup seçmelisin');
  final gruplar = [for (final s in sutunlar) _sayisal(veri, s)];
  if (gruplar.every(_sabitMi)) {
    throw const AnalizHatasi('Grupların içinde hiç değişkenlik yok (her grupta değerler aynı); F hesaplanamaz');
  }
  final hepsi = [for (final g in gruplar) ...g];
  final genel = _ort(hepsi);
  var arasi = 0.0, ici = 0.0;
  for (final g in gruplar) {
    final m = _ort(g);
    arasi += g.length * (m - genel) * (m - genel);
    ici += _toplam(g.map((v) => (v - m) * (v - m)));
  }
  final k = gruplar.length, n = hepsi.length;
  final f = (arasi / (k - 1)) / (ici / (n - k));
  final p = fUst(f, k - 1.0, n - k.toDouble());
  return {
    'F': _f(f),
    'sd1': k - 1,
    'sd2': n - k,
    'p': _f(p),
    'eta_kare': _f(arasi / (arasi + ici)),
    'ortalamalar': {for (var i = 0; i < k; i++) sutunlar[i]: _f(_ort(gruplar[i]))},
    'yorum': _yorum(p, alfa),
  };
}

/// Python'un str() karşılığı: tam sayı değerli ondalık "1.0" yazılır (web'de de).
String _metin(Object v) {
  if (v is double && v.isFinite && v == v.truncateToDouble()) return '${v.toInt()}.0';
  return '$v';
}

Map<String, dynamic> _kiKare(Veri veri, String sutun1, String sutun2, double alfa) {
  final df = _cerceve(veri, [sutun1, sutun2], enAz: 2, sayisal: false, yetersiz: 'En az 2 eksiksiz satır gerekli');
  final a = [for (final s in df) _metin(s[0])], b = [for (final s in df) _metin(s[1])];
  final satirlar = a.toSet().toList()..sort(), sutunlar = b.toSet().toList()..sort();
  if (satirlar.length < 2 || sutunlar.length < 2) {
    throw const AnalizHatasi('Her değişkende en az 2 farklı kategori olmalı');
  }
  final tablo = List.generate(satirlar.length, (_) => List.filled(sutunlar.length, 0));
  for (var i = 0; i < a.length; i++) {
    tablo[satirlar.indexOf(a[i])][sutunlar.indexOf(b[i])]++;
  }
  final n = a.length;
  final satirTop = [for (final r in tablo) r.fold(0, (x, y) => x + y)];
  final sutunTop = [for (var j = 0; j < sutunlar.length; j++) tablo.fold(0, (x, r) => x + r[j])];
  final sd = (satirlar.length - 1) * (sutunlar.length - 1);
  var ki = 0.0, kucuk = 0, enKucuk = double.infinity;
  for (var i = 0; i < satirlar.length; i++) {
    for (var j = 0; j < sutunlar.length; j++) {
      final beklenen = satirTop[i] * sutunTop[j] / n;
      if (beklenen < 5) kucuk++;
      enKucuk = math.min(enKucuk, beklenen);
      var gozlenen = tablo[i][j].toDouble();
      if (sd == 1) {
        // Yates süreklilik düzeltmesi (scipy varsayılanı)
        final fark = beklenen - gozlenen;
        gozlenen += math.min(0.5, fark.abs()) * fark.sign;
      }
      ki += (gozlenen - beklenen) * (gozlenen - beklenen) / beklenen;
    }
  }
  final p = kiKareUst(ki, sd.toDouble());
  final goze = satirlar.length * sutunlar.length;
  return {
    'ki_kare': _f(ki),
    'sd': sd,
    'p': _f(p),
    'duzeltme': sd == 1 ? 'Yates (2×2)' : 'Yok',
    'en_kucuk_beklenen': _f(enKucuk),
    'capraz_tablo': {'satirlar': satirlar, 'sutunlar': sutunlar, 'degerler': tablo},
    'yorum': _yorum(p, alfa),
    // Cochran kuralı: beklenen frekansların en çok %20'si 5'ten küçük, hiçbiri 1'den küçük olmamalı.
    if (kucuk > 0.2 * goze || enKucuk < 1)
      'uyari': '$goze gözenin $kucuk tanesinde beklenen frekans 5\'ten küçük; χ² yaklaşımı güvenilir olmayabilir. '
          'Kategorileri birleştirmeyi ya da 2×2 tabloda Fisher kesin testini düşün.',
  };
}

// ---------- korelasyon / regresyon ----------

Map<String, dynamic> _korelasyon(Veri veri, String x, String y, String yontem, double alfa) {
  final df = _cerceve(veri, [x, y], enAz: 3, yetersiz: 'En az 3 eksiksiz satır gerekli');
  var a = _kolon(df, 0), b = _kolon(df, 1);
  _sabitDegil(a, x, 'korelasyon');
  _sabitDegil(b, y, 'korelasyon');
  final n = df.length;
  double r, p;
  if (yontem == 'spearman') {
    r = _pearsonR(_siralar(a), _siralar(b));
    final t = r * math.sqrt(math.max(0, (n - 2) / ((r + 1) * (1 - r))));
    p = tIkiYonlu(t, n - 2.0);
  } else {
    r = _pearsonR(a, b);
    // r'nin boş hipotez dağılımı (-1, 1) üzerinde Beta(n/2-1, n/2-1)
    final k = n / 2 - 1;
    p = r.isNaN ? double.nan : 2 * betaI(k, k, (1 - r.abs()) / 2);
  }
  return {'r': _f(r), 'p': _f(p), 'n': n, 'yontem': yontem, 'yorum': _yorum(p, alfa)};
}

/// Simetrik pozitif tanımlı olmayabilecek kare matrisin tersi (Gauss-Jordan, kısmi pivot).
List<List<double>> matrisTersi(List<List<double>> a) {
  final n = a.length;
  final m = [
    for (var i = 0; i < n; i++) [...a[i], for (var j = 0; j < n; j++) i == j ? 1.0 : 0.0],
  ];
  for (var c = 0; c < n; c++) {
    var pivot = c;
    for (var r = c + 1; r < n; r++) {
      if (m[r][c].abs() > m[pivot][c].abs()) pivot = r;
    }
    if (m[pivot][c].abs() < 1e-12 * (1 + a[c][c].abs())) {
      throw const AnalizHatasi('Bağımsız değişkenler birbirinin doğrusal birleşimi; birini çıkar');
    }
    final t = m[c];
    m[c] = m[pivot];
    m[pivot] = t;
    final bol = m[c][c];
    for (var j = 0; j < 2 * n; j++) {
      m[c][j] /= bol;
    }
    for (var r = 0; r < n; r++) {
      if (r == c) continue;
      final k = m[r][c];
      if (k == 0) continue;
      for (var j = 0; j < 2 * n; j++) {
        m[r][j] -= k * m[c][j];
      }
    }
  }
  return [for (final r in m) r.sublist(n)];
}

Map<String, dynamic> _regresyon(Veri veri, String y, List<String> x, double alfa) {
  final adlar = {y, ...x}.toList(); // sunucudaki sözlük gibi tekrarları atar
  final df = _cerceve(veri, adlar, enAz: x.length + 2, yetersiz: 'Bu kadar değişken için yeterli satır yok');
  final yi = adlar.indexOf(y);
  final xi = [for (final s in x) adlar.indexOf(s)];
  _sabitDegil(_kolon(df, yi), y, 'regresyon');
  for (var i = 0; i < x.length; i++) {
    _sabitDegil(_kolon(df, xi[i]), x[i], 'regresyon');
  }
  final n = df.length, k = x.length + 1;
  final X = [for (final s in df) [1.0, for (final i in xi) s[i] as double]];
  final Y = [for (final s in df) s[yi] as double];
  final xtx = List.generate(k, (i) => List.generate(k, (j) => _toplam([for (final r in X) r[i] * r[j]])));
  final xty = List.generate(k, (i) => _toplam([for (var r = 0; r < n; r++) X[r][i] * Y[r]]));
  final inv = matrisTersi(xtx);
  final beta = List.generate(k, (i) => _toplam([for (var j = 0; j < k; j++) inv[i][j] * xty[j]]));
  final artik = [for (var r = 0; r < n; r++) Y[r] - _toplam([for (var j = 0; j < k; j++) X[r][j] * beta[j]])];
  final ssr = _toplam(artik.map((e) => e * e));
  final my = _ort(Y);
  final sst = _toplam(Y.map((v) => (v - my) * (v - my)));
  final sdArtik = (n - k).toDouble();
  final s2 = ssr / sdArtik;
  final r2 = 1 - ssr / sst;
  final f = ((sst - ssr) / (k - 1)) / s2;
  final kritik = TDagilimi(sdArtik).ters(1 - alfa / 2);
  final fp = fUst(f, k - 1.0, sdArtik);
  return {
    'katsayilar': [
      for (var i = 0; i < k; i++)
        () {
          final se = math.sqrt(inv[i][i] * s2), t = beta[i] / se;
          return {
            'degisken': i == 0 ? 'const' : x[i - 1],
            'katsayi': _f(beta[i]),
            'std_hata': _f(se),
            't': _f(t),
            'p': _f(tIkiYonlu(t, sdArtik)),
            'alt_ga': _f(beta[i] - kritik * se),
            'ust_ga': _f(beta[i] + kritik * se),
          };
        }(),
    ],
    'r2': _f(r2),
    'duzeltilmis_r2': _f(1 - (n - 1) / sdArtik * (1 - r2)),
    'guven': _f(1 - alfa),
    'F': _f(f),
    'F_p': _f(fp),
    'n': n,
    'yorum': _yorum(fp, alfa),
  };
}

// ---------- grafik verileri ----------

Map<String, dynamic> _histogram(Veri veri, String sutun, int kutu) {
  if (kutu < 1) throw const AnalizHatasi('Aralık sayısı en az 1 olmalı');
  final x = _sayisal(veri, sutun);
  var ilk = x.reduce(math.min), son = x.reduce(math.max);
  if (ilk == son) {
    ilk -= 0.5;
    son += 0.5;
  }
  // numpy.linspace ve numpy.histogram'ın eşit genişlikli kutu yolu
  final adim = (son - ilk) / kutu;
  final sinirlar = [for (var i = 0; i < kutu; i++) i * adim + ilk, son];
  final sayilar = List.filled(kutu, 0);
  final olcek = kutu / (son - ilk);
  for (final v in x) {
    var i = ((v - ilk) * olcek).toInt();
    if (i == kutu) i--;
    if (v < sinirlar[i]) {
      i--;
    } else if (i != kutu - 1 && v >= sinirlar[i + 1]) {
      i++;
    }
    sayilar[i]++;
  }
  return {'grafik': 'histogram', 'sayilar': sayilar, 'sinirlar': [for (final v in sinirlar) _f(v)]};
}

Map<String, dynamic> _kutu(Veri veri, List<String> sutunlar) => {
      'grafik': 'kutu',
      'kutular': [
        for (final s in sutunlar)
          () {
            final x = _sayisal(veri, s);
            final sirali = _sirala(x);
            final q1 = yuzdelik(sirali, 25), med = yuzdelik(sirali, 50), q3 = yuzdelik(sirali, 75);
            final alt = q1 - 1.5 * (q3 - q1), ust = q3 + 1.5 * (q3 - q1);
            final icerde = x.where((v) => v >= alt && v <= ust);
            return {
              'sutun': s,
              'alt_biyik': _f(icerde.reduce(math.min)),
              'q1': _f(q1),
              'medyan': _f(med),
              'q3': _f(q3),
              'ust_biyik': _f(icerde.reduce(math.max)),
              'aykirilar': [for (final v in x) if (v < alt || v > ust) _f(v)],
            };
          }(),
      ],
    };

Map<String, dynamic> _sacilim(Veri veri, String x, String y) {
  final df = _cerceve(veri, [x, y], enAz: 2, yetersiz: 'En az 2 eksiksiz satır gerekli');
  final a = _kolon(df, 0), b = _kolon(df, 1);
  if (_sabitMi(a)) throw AnalizHatasi("'$x' sütunundaki değerlerin hepsi aynı; regresyon doğrusu çizilemez");
  final ma = _ort(a), mb = _ort(b);
  var sab = 0.0, saa = 0.0;
  for (var i = 0; i < a.length; i++) {
    sab += (a[i] - ma) * (b[i] - mb);
    saa += (a[i] - ma) * (a[i] - ma);
  }
  final egim = sab / saa;
  double yuvarla(double v) => double.parse(v.toStringAsFixed(6));
  return {
    'grafik': 'sacilim',
    'noktalar': [for (var i = 0; i < a.length; i++) [yuvarla(a[i]), yuvarla(b[i])]],
    'egim': _f(egim),
    'kesisim': _f(mb - egim * ma),
  };
}
