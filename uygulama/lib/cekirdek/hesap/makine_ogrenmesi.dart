/// Makine Öğrenmesi modülünün hesapları: lojistik regresyon, k-ortalamalar, karar ağacı (CART), PCA.
/// Hepsi cihazda saf Dart ile çalışır, veri dışarı gönderilmez. Eksik değerli satırlar çıkarılır.
library;

import 'dart:math' as math;

import 'analizler.dart' show AnalizHatasi, Veri, matrisTersi;
import 'arka_plan.dart' show buyukVeriEsigi;
import 'dagilimlar.dart' show kiKareUst, normalUst;

/// Seçilen sütunlarda eksiği olmayan satırlar. [sayisal] sütunlar sayı olmalı.
({List<int> satirlar, List<List<double>> x}) _satirlar(Veri veri, List<String> sayisal, {String? hedef}) {
  for (final s in [...sayisal, ?hedef]) {
    if (!veri.containsKey(s)) throw AnalizHatasi('"$s" sütunu yok');
  }
  final n = [...sayisal, ?hedef].map((s) => veri[s]!.length).fold(1 << 30, math.min);
  final satirlar = <int>[], x = <List<double>>[];
  for (var i = 0; i < n; i++) {
    if (hedef != null && veri[hedef]![i] == null) continue;
    final r = [for (final s in sayisal) veri[s]![i]];
    if (r.any((v) => v == null)) continue;
    if (r.any((v) => v is! num)) {
      throw AnalizHatasi('${sayisal[r.indexWhere((v) => v != null && v is! num)]} sütununda sayı olmayan değer var');
    }
    satirlar.add(i);
    x.add([for (final v in r) (v as num).toDouble()]);
  }
  return (satirlar: satirlar, x: x);
}

/// Sınıf etiketleri: sayılar sayı sırasıyla, diğerleri metin sırasıyla.
List<Object> _siniflar(Iterable<Object?> degerler) {
  final s = degerler.whereType<Object>().toSet().toList();
  s.sort((a, b) => a is num && b is num ? a.compareTo(b) : '$a'.compareTo('$b'));
  return s;
}

List<double> _ortalamalar(List<List<double>> x) =>
    [for (var j = 0; j < x[0].length; j++) x.fold(0.0, (t, r) => t + r[j]) / x.length];

List<double> _ss(List<List<double>> x, List<double> m) => [
      for (var j = 0; j < m.length; j++)
        math.sqrt(x.fold(0.0, (t, r) => t + (r[j] - m[j]) * (r[j] - m[j])) / (x.length - 1)),
    ];

List<List<double>> _standartla(List<List<double>> x, List<String> adlar) {
  final m = _ortalamalar(x), s = _ss(x, m);
  for (var j = 0; j < s.length; j++) {
    if (s[j] == 0) throw AnalizHatasi('${adlar[j]} sütunu sabit; çıkar');
  }
  return [for (final r in x) [for (var j = 0; j < r.length; j++) (r[j] - m[j]) / s[j]]];
}

/// Karmaşıklık matrisi: satır gerçek, sütun tahmin.
List<List<int>> _karmasiklik(List<int> gercek, List<int> tahmin, int k) {
  final m = List.generate(k, (_) => List.filled(k, 0));
  for (var i = 0; i < gercek.length; i++) {
    m[gercek[i]][tahmin[i]]++;
  }
  return m;
}

// ───────────────────────── Lojistik regresyon ─────────────────────────

typedef LojistikKatsayi = ({String ad, double b, double se, double z, double p, double oddsOrani});

class LojistikSonuc {
  final List<LojistikKatsayi> katsayilar;
  final int n, iterasyon;

  /// [negatif, pozitif]: modellenen olasılık pozitif sınıfındır.
  final List<Object> siniflar;
  final double logOlabilirlik, sifirLogOlabilirlik, kiKare, p, dogruluk;
  final int sd;

  /// Eşik ,5; satır gerçek, sütun tahmin.
  final List<List<int>> karmasiklik;
  const LojistikSonuc({
    required this.katsayilar,
    required this.n,
    required this.iterasyon,
    required this.siniflar,
    required this.logOlabilirlik,
    required this.sifirLogOlabilirlik,
    required this.kiKare,
    required this.sd,
    required this.p,
    required this.dogruluk,
    required this.karmasiklik,
  });

  /// McFadden sözde R².
  double get mcFadden => 1 - logOlabilirlik / sifirLogOlabilirlik;
}

/// Newton-Raphson (IRLS) ile en çok olabilirlik; statsmodels Logit ile aynı model.
LojistikSonuc lojistikRegresyon(Veri veri, String y, List<String> xler) {
  if (xler.isEmpty) throw const AnalizHatasi('En az bir bağımsız değişken seç');
  if (xler.contains(y)) throw const AnalizHatasi('Sonuç değişkeni bağımsız değişkenlerde olamaz');
  final d = _satirlar(veri, xler, hedef: y);
  final hedefler = [for (final i in d.satirlar) veri[y]![i] as Object];
  final siniflar = _siniflar(hedefler);
  if (siniflar.length != 2) {
    throw AnalizHatasi('Sonuç değişkeninde tam iki farklı değer olmalı (şu an ${siniflar.length})');
  }
  final Y = [for (final h in hedefler) h == siniflar[1] ? 1.0 : 0.0];
  final X = [for (final r in d.x) [1.0, ...r]];
  final n = X.length, k = X[0].length;
  if (n < k + 2) throw const AnalizHatasi('Bu kadar değişken için yeterli satır yok');

  var b = List.filled(k, 0.0);
  var iterasyon = 0;
  late List<List<double>> hTers;
  List<double> olasilik(List<double> b) => [
        for (final r in X) 1 / (1 + math.exp(-[for (var j = 0; j < k; j++) r[j] * b[j]].fold(0.0, (a, c) => a + c))),
      ];
  while (true) {
    iterasyon++;
    final pr = olasilik(b);
    final h = List.generate(k, (i) => List.generate(k, (j) {
          var t = 0.0;
          for (var r = 0; r < n; r++) {
            t += X[r][i] * X[r][j] * pr[r] * (1 - pr[r]);
          }
          return t;
        }));
    final g = List.generate(k, (i) {
      var t = 0.0;
      for (var r = 0; r < n; r++) {
        t += X[r][i] * (Y[r] - pr[r]);
      }
      return t;
    });
    hTers = matrisTersi(h);
    final adim = [for (var i = 0; i < k; i++) [for (var j = 0; j < k; j++) hTers[i][j] * g[j]].fold(0.0, (a, c) => a + c)];
    b = [for (var i = 0; i < k; i++) b[i] + adim[i]];
    if (adim.every((a) => a.abs() < 1e-10)) break;
    if (iterasyon >= 100 || b.any((v) => v.abs() > 50 || v.isNaN)) {
      throw const AnalizHatasi(
          'Model yakınsamadı: bir değişken sonucu tam ayırıyor olabilir (tam ayrışma). O değişkeni çıkar ya da daha çok veri ekle');
    }
  }
  final pr = olasilik(b);
  double ln(double v) => math.log(math.max(v, 1e-300));
  final ll = [for (var r = 0; r < n; r++) Y[r] * ln(pr[r]) + (1 - Y[r]) * ln(1 - pr[r])].fold(0.0, (a, c) => a + c);
  final oran = Y.fold(0.0, (a, c) => a + c) / n;
  final ll0 = n * (oran * ln(oran) + (1 - oran) * ln(1 - oran));
  final tahmin = [for (final v in pr) v >= .5 ? 1 : 0];
  final gercek = [for (final v in Y) v.round()];
  final kiKare = 2 * (ll - ll0);
  return LojistikSonuc(
    katsayilar: [
      for (var i = 0; i < k; i++)
        () {
          final se = math.sqrt(hTers[i][i]), z = b[i] / se;
          return (ad: i == 0 ? 'Sabit' : xler[i - 1], b: b[i], se: se, z: z, p: 2 * normalUst(z.abs()), oddsOrani: math.exp(b[i]));
        }(),
    ],
    n: n,
    iterasyon: iterasyon,
    siniflar: siniflar,
    logOlabilirlik: ll,
    sifirLogOlabilirlik: ll0,
    kiKare: kiKare,
    sd: k - 1,
    p: kiKareUst(kiKare, k - 1.0),
    dogruluk: [for (var i = 0; i < n; i++) tahmin[i] == gercek[i] ? 1 : 0].fold(0, (a, c) => a + c) / n,
    karmasiklik: _karmasiklik(gercek, tahmin, 2),
  );
}

// ───────────────────────── k-ortalamalar ─────────────────────────

class KOrtalamalarSonuc {
  final int k;

  /// Etiketlerin ait olduğu veri satırları.
  final List<int> satirlar;
  final List<int> etiketler;

  /// Merkezler özgün birimlerde.
  final List<List<double>> merkezler;
  final List<int> boyutlar;

  /// Küme içi kareler toplamı (standartlaştırıldıysa standart birimlerde).
  final double icKareler, toplamKareler;
  const KOrtalamalarSonuc({
    required this.k,
    required this.satirlar,
    required this.etiketler,
    required this.merkezler,
    required this.boyutlar,
    required this.icKareler,
    required this.toplamKareler,
  });

  /// Kümelerin açıkladığı değişim oranı (ara kareler / toplam kareler).
  double get aciklanan => 1 - icKareler / toplamKareler;
}

double _uzaklik2(List<double> a, List<double> b) {
  var t = 0.0;
  for (var j = 0; j < a.length; j++) {
    t += (a[j] - b[j]) * (a[j] - b[j]);
  }
  return t;
}

/// k-means++ başlangıçlı Lloyd algoritması; [deneme] farklı başlangıçtan en iyisi seçilir.
/// Aynı [tohum] aynı sonucu verir.
KOrtalamalarSonuc kOrtalamalar(Veri veri, List<String> sutunlar, int k,
    {bool standartla = true, int tohum = 42, int deneme = 10}) {
  if (sutunlar.isEmpty) throw const AnalizHatasi('En az bir sütun seç');
  final d = _satirlar(veri, sutunlar);
  final n = d.x.length;
  if (k < 1) throw const AnalizHatasi('Küme sayısı en az 1 olmalı');
  if (n < k) throw AnalizHatasi('$k küme için en az $k eksiksiz satır gerekli');
  final x = standartla ? _standartla(d.x, sutunlar) : d.x;
  final rnd = math.Random(tohum);
  ({List<int> e, List<List<double>> m, double ic})? enIyi;
  // Büyük veride k-means++ başlangıcı zaten iyi; 10 deneme saniyeler sürer, 3 yeter.
  final denemeSayisi = n > buyukVeriEsigi ? math.min(deneme, 3) : deneme;
  for (var t = 0; t < denemeSayisi; t++) {
    // k-means++: her yeni merkez, en yakın merkeze uzaklığın karesiyle orantılı olasılıkla seçilir.
    final m = [List.of(x[rnd.nextInt(n)])];
    final en = [for (final r in x) _uzaklik2(r, m[0])];
    while (m.length < k) {
      final top = en.fold(0.0, (a, c) => a + c);
      var i = 0;
      if (top > 0) {
        var u = rnd.nextDouble() * top;
        while (i < n - 1 && (u -= en[i]) > 0) {
          i++;
        }
      } else {
        i = rnd.nextInt(n);
      }
      m.add(List.of(x[i]));
      for (var r = 0; r < n; r++) {
        en[r] = math.min(en[r], _uzaklik2(x[r], m.last));
      }
    }
    // Lloyd: her turda tek geçişte atama, tek geçişte merkez toplamları (100 000 satırda önemli).
    final p = x[0].length;
    final e = List.filled(n, -1), say = List.filled(k, 0), top = List.filled(k * p, 0.0);
    for (var iter = 0; iter < 300; iter++) {
      var degisti = false;
      for (var r = 0; r < n; r++) {
        final xr = x[r];
        var b = 0, bd = _uzaklik2(xr, m[0]);
        for (var c = 1; c < k; c++) {
          final dc = _uzaklik2(xr, m[c]);
          if (dc < bd) {
            b = c;
            bd = dc;
          }
        }
        if (e[r] != b) {
          e[r] = b;
          degisti = true;
        }
      }
      say.fillRange(0, k, 0);
      top.fillRange(0, k * p, 0.0);
      for (var r = 0; r < n; r++) {
        final c = e[r], xr = x[r];
        say[c]++;
        for (var j = 0; j < p; j++) {
          top[c * p + j] += xr[j];
        }
      }
      for (var c = 0; c < k; c++) {
        if (say[c] == 0) {
          // Boş küme: merkezine en uzak noktayı yeni merkez yap.
          var uzak = 0;
          for (var r = 1; r < n; r++) {
            if (_uzaklik2(x[r], m[e[r]]) > _uzaklik2(x[uzak], m[e[uzak]])) uzak = r;
          }
          m[c] = List.of(x[uzak]);
        } else {
          m[c] = [for (var j = 0; j < p; j++) top[c * p + j] / say[c]];
        }
      }
      if (!degisti) break;
    }
    final ic = [for (var r = 0; r < n; r++) _uzaklik2(x[r], m[e[r]])].fold(0.0, (a, c) => a + c);
    if (enIyi == null || ic < enIyi.ic - 1e-12) enIyi = (e: e, m: m, ic: ic);
  }
  final e = enIyi!.e;
  final genel = _ortalamalar(x);
  return KOrtalamalarSonuc(
    k: k,
    satirlar: d.satirlar,
    etiketler: e,
    merkezler: [
      for (var c = 0; c < k; c++)
        () {
          final uyeler = [for (var r = 0; r < n; r++) if (e[r] == c) d.x[r]];
          return uyeler.isEmpty ? List.filled(sutunlar.length, double.nan) : _ortalamalar(uyeler);
        }(),
    ],
    boyutlar: [for (var c = 0; c < k; c++) e.where((v) => v == c).length],
    icKareler: enIyi.ic,
    toplamKareler: [for (final r in x) _uzaklik2(r, genel)].fold(0.0, (a, c) => a + c),
  );
}

/// Dirsek yöntemi: k = 1…[enCok] için küme içi kareler toplamı.
/// [orneklem]den büyük veride sabit tohumla seçilen bu kadar satır kullanılır: eğrinin biçimi için yeterli,
/// 100 000 satırda onlarca saniye kazandırır.
List<double> dirsek(Veri veri, List<String> sutunlar, {int enCok = 8, bool standartla = true, int orneklem = 5000}) {
  final d = _satirlar(veri, sutunlar);
  var v = veri;
  if (d.x.length > orneklem) {
    final secilen = (List.of(d.satirlar)..shuffle(math.Random(1))).take(orneklem).toList()..sort();
    v = {for (final s in sutunlar) s: [for (final i in secilen) veri[s]![i]]};
  }
  final n = math.min(d.x.length, orneklem);
  return [
    for (var k = 1; k <= math.min(enCok, n); k++) kOrtalamalar(v, sutunlar, k, standartla: standartla, deneme: 3).icKareler,
  ];
}

// ───────────────────────── Karar ağacı (CART) ─────────────────────────

class AgacDugumu {
  /// Bölünme: [degisken] ≤ [esik] ise sol, değilse sağ. Yaprakta null.
  final int? degisken;
  final double? esik;
  final AgacDugumu? sol, sag;

  /// Düğümdeki her sınıfın gözlem sayısı.
  final List<int> sayilar;
  final double gini;
  const AgacDugumu({required this.sayilar, required this.gini, this.degisken, this.esik, this.sol, this.sag});

  bool get yaprak => degisken == null;
  int get n => sayilar.fold(0, (a, c) => a + c);

  /// Çoğunluk sınıfı (eşitlikte ilk sınıf).
  int get sinif {
    var b = 0;
    for (var c = 1; c < sayilar.length; c++) {
      if (sayilar[c] > sayilar[b]) b = c;
    }
    return b;
  }

  int tahmin(List<double> x) => yaprak ? sinif : (x[degisken!] <= esik! ? sol! : sag!).tahmin(x);
}

class AgacSonuc {
  final AgacDugumu kok;
  final List<String> degiskenler;
  final List<Object> siniflar;
  final int n;
  final double dogruluk;

  /// Gini azalışına göre değişken önemleri (toplamı 1).
  final List<double> onem;
  final List<List<int>> karmasiklik;
  const AgacSonuc({
    required this.kok,
    required this.degiskenler,
    required this.siniflar,
    required this.n,
    required this.dogruluk,
    required this.onem,
    required this.karmasiklik,
  });

  int get yaprakSayisi {
    int say(AgacDugumu d) => d.yaprak ? 1 : say(d.sol!) + say(d.sag!);
    return say(kok);
  }
}

double _gini(List<int> s) {
  final n = s.fold(0, (a, c) => a + c);
  return n == 0 ? 0 : 1 - s.fold(0.0, (a, c) => a + (c / n) * (c / n));
}

/// Sınıflandırma ağacı: Gini safsızlığını en çok azaltan bölünme seçilir (scikit-learn
/// DecisionTreeClassifier ile aynı ölçüt). Eşitlikte önce gelen değişken ve küçük eşik seçilir.
AgacSonuc kararAgaci(Veri veri, String y, List<String> xler, {int enDerin = 3, int enAzYaprak = 5}) {
  if (xler.isEmpty) throw const AnalizHatasi('En az bir bağımsız değişken seç');
  if (xler.contains(y)) throw const AnalizHatasi('Sonuç değişkeni bağımsız değişkenlerde olamaz');
  final d = _satirlar(veri, xler, hedef: y);
  final hedefler = [for (final i in d.satirlar) veri[y]![i] as Object];
  final siniflar = _siniflar(hedefler);
  if (siniflar.length < 2) throw const AnalizHatasi('Sonuç değişkeninde en az iki farklı değer olmalı');
  if (siniflar.length > 20) throw const AnalizHatasi('Sonuç değişkeninde 20\'den çok sınıf var; kategorik bir sütun seç');
  final Y = [for (final h in hedefler) siniflar.indexOf(h)];
  final X = d.x, n = X.length, p = xler.length, k = siniflar.length;
  if (n < 2 * enAzYaprak) throw AnalizHatasi('En az ${2 * enAzYaprak} eksiksiz satır gerekli');
  final onem = List.filled(p, 0.0);

  List<int> say(List<int> idx) {
    final s = List.filled(k, 0);
    for (final i in idx) {
      s[Y[i]]++;
    }
    return s;
  }

  AgacDugumu kur(List<int> idx, int derinlik) {
    final s = say(idx);
    final g = _gini(s);
    if (derinlik >= enDerin || g == 0 || idx.length < 2 * enAzYaprak) return AgacDugumu(sayilar: s, gini: g);
    ({int j, double esik, double kazanc})? enIyi;
    for (var j = 0; j < p; j++) {
      final sirali = [...idx]..sort((a, b) => X[a][j].compareTo(X[b][j]));
      final sol = List.filled(k, 0), sag = List.of(s);
      for (var i = 0; i < sirali.length - 1; i++) {
        sol[Y[sirali[i]]]++;
        sag[Y[sirali[i]]]--;
        final a = X[sirali[i]][j], b = X[sirali[i + 1]][j];
        final nl = i + 1, nr = sirali.length - nl;
        if (a == b || nl < enAzYaprak || nr < enAzYaprak) continue;
        final kazanc = g - (nl * _gini(sol) + nr * _gini(sag)) / sirali.length;
        if (enIyi == null || kazanc > enIyi.kazanc + 1e-12) enIyi = (j: j, esik: (a + b) / 2, kazanc: kazanc);
      }
    }
    if (enIyi == null || enIyi.kazanc <= 1e-12) return AgacDugumu(sayilar: s, gini: g);
    onem[enIyi.j] += enIyi.kazanc * idx.length;
    final b = enIyi;
    return AgacDugumu(
      sayilar: s,
      gini: g,
      degisken: b.j,
      esik: b.esik,
      sol: kur([for (final i in idx) if (X[i][b.j] <= b.esik) i], derinlik + 1),
      sag: kur([for (final i in idx) if (X[i][b.j] > b.esik) i], derinlik + 1),
    );
  }

  final kok = kur(List.generate(n, (i) => i), 0);
  final tahmin = [for (final r in X) kok.tahmin(r)];
  final top = onem.fold(0.0, (a, c) => a + c);
  return AgacSonuc(
    kok: kok,
    degiskenler: xler,
    siniflar: siniflar,
    n: n,
    dogruluk: [for (var i = 0; i < n; i++) tahmin[i] == Y[i] ? 1 : 0].fold(0, (a, c) => a + c) / n,
    onem: [for (final o in onem) top == 0 ? 0.0 : o / top],
    karmasiklik: _karmasiklik(Y, tahmin, k),
  );
}

// ───────────────────────── Temel bileşenler analizi ─────────────────────────

class PcaSonuc {
  final List<String> degiskenler;
  final int n;

  /// Büyükten küçüğe özdeğerler.
  final List<double> ozdegerler;

  /// vektorler[b][j]: b. bileşende j. değişkenin ağırlığı (birim uzunlukta özvektör).
  final List<List<double>> vektorler;

  /// skorlar[i][b]: i. satırın b. bileşen puanı.
  final List<List<double>> skorlar;
  final List<int> satirlar;
  const PcaSonuc({
    required this.degiskenler,
    required this.n,
    required this.ozdegerler,
    required this.vektorler,
    required this.skorlar,
    required this.satirlar,
  });

  double get toplam => ozdegerler.fold(0.0, (a, c) => a + c);
  List<double> get oranlar => [for (final o in ozdegerler) o / toplam];

  /// Bileşen yükü: değişkenle bileşen arasındaki korelasyon (standartlaştırılmış veride).
  double yuk(int b, int j) => vektorler[b][j] * math.sqrt(math.max(0, ozdegerler[b]));
}

/// Kovaryans (standartlaştırılırsa korelasyon) matrisinin özayrışımı; Jacobi yöntemi.
/// İşaret: her bileşende mutlak değerce en büyük ağırlık pozitif yapılır.
PcaSonuc pca(Veri veri, List<String> sutunlar, {bool standartla = true}) {
  if (sutunlar.length < 2) throw const AnalizHatasi('En az iki sütun seç');
  final d = _satirlar(veri, sutunlar);
  final n = d.x.length, p = sutunlar.length;
  if (n < 3) throw const AnalizHatasi('En az 3 eksiksiz satır gerekli');
  final m = _ortalamalar(d.x);
  final x = standartla ? _standartla(d.x, sutunlar) : [for (final r in d.x) [for (var j = 0; j < p; j++) r[j] - m[j]]];
  final a = List.generate(p, (i) => List.generate(p, (j) => x.fold(0.0, (t, r) => t + r[i] * r[j]) / (n - 1)));
  final v = List.generate(p, (i) => List.generate(p, (j) => i == j ? 1.0 : 0.0));
  for (var tur = 0; tur < 100; tur++) {
    var disi = 0.0;
    for (var i = 0; i < p; i++) {
      for (var j = i + 1; j < p; j++) {
        disi += a[i][j] * a[i][j];
      }
    }
    if (disi < 1e-22) break;
    for (var i = 0; i < p; i++) {
      for (var j = i + 1; j < p; j++) {
        if (a[i][j].abs() < 1e-300) continue;
        final teta = (a[j][j] - a[i][i]) / (2 * a[i][j]);
        // a[i][j]'yi sıfırlayan dönme (Numerical Recipes, Jacobi).
        final t = teta == 0 ? 1.0 : teta.sign / (teta.abs() + math.sqrt(teta * teta + 1));
        final c = 1 / math.sqrt(t * t + 1), s = t * c;
        for (var r = 0; r < p; r++) {
          final ari = a[r][i], arj = a[r][j];
          a[r][i] = c * ari - s * arj;
          a[r][j] = s * ari + c * arj;
        }
        for (var r = 0; r < p; r++) {
          final air = a[i][r], ajr = a[j][r];
          a[i][r] = c * air - s * ajr;
          a[j][r] = s * air + c * ajr;
        }
        for (var r = 0; r < p; r++) {
          final vri = v[r][i], vrj = v[r][j];
          v[r][i] = c * vri - s * vrj;
          v[r][j] = s * vri + c * vrj;
        }
      }
    }
  }
  final sira = List.generate(p, (i) => i)..sort((i, j) => a[j][j].compareTo(a[i][i]));
  final vektorler = [
    for (final b in sira)
      () {
        final vek = [for (var r = 0; r < p; r++) v[r][b]];
        var enb = 0;
        for (var r = 1; r < p; r++) {
          if (vek[r].abs() > vek[enb].abs()) enb = r;
        }
        return vek[enb] < 0 ? [for (final e in vek) -e] : vek;
      }(),
  ];
  return PcaSonuc(
    degiskenler: sutunlar,
    n: n,
    ozdegerler: [for (final b in sira) math.max(0, a[b][b]).toDouble()],
    vektorler: vektorler,
    skorlar: [
      for (final r in x) [for (final vek in vektorler) [for (var j = 0; j < p; j++) r[j] * vek[j]].fold(0.0, (t, c) => t + c)],
    ],
    satirlar: d.satirlar,
  );
}
