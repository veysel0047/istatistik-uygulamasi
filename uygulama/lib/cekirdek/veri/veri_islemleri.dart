/// Veri Yönetimi'nin saf işlemleri: eksik veri, aykırı değer, filtre, sıralama, dönüştürme, tür.
/// Her işlem yeni bir veri haritası döner; girdiye dokunmaz (geri alma bunun üstüne kurulu).
/// Satır = sütunlardaki aynı sıra. Kısa sütunlar satır işlemlerinden önce eksikle (null) doldurulur.
library;

import 'dart:math' as math;

import '../hesap/analizler.dart' show Veri, sayiya, yuzdelik;

bool eksikMi(Object? v) => v == null || (v is String && v.trim().isEmpty) || (v is double && v.isNaN);

int satirSayisi(Veri v) => v.values.fold(0, (m, s) => math.max(m, s.length));

/// Bütün sütunları en uzun sütunun boyuna eksikle uzatır.
Veri hizala(Veri v) {
  final n = satirSayisi(v);
  return {for (final MapEntry(:key, :value) in v.entries) key: [...value, ...List.filled(n - value.length, null)]};
}

/// Sütundaki her değer (eksikler hariç) sayıya çevrilebiliyor mu?
bool sayisalMi(List<dynamic> s) {
  final dolu = s.where((e) => !eksikMi(e));
  return dolu.isNotEmpty && dolu.every((e) => sayiya(e) != null);
}

Map<String, int> eksikSayilari(Veri v) {
  final h = hizala(v);
  return {for (final MapEntry(:key, :value) in h.entries) key: value.where(eksikMi).length};
}

Veri _satirSec(Veri v, bool Function(int i, Veri h) tut) {
  final h = hizala(v), n = satirSayisi(h);
  final kalan = [for (var i = 0; i < n; i++) if (tut(i, h)) i];
  return {for (final MapEntry(:key, :value) in h.entries) key: [for (final i in kalan) value[i]]};
}

/// [sutunlar]'dan herhangi birinde eksik olan satırları siler (liste bazında silme).
Veri eksikSatirlariSil(Veri v, Iterable<String> sutunlar) =>
    _satirSec(v, (i, h) => !sutunlar.any((s) => eksikMi(h[s]![i])));

Veri satirlariSil(Veri v, Set<int> satirlar) => _satirSec(v, (i, _) => !satirlar.contains(i));

enum Doldurma {
  ortalama('Ortalama', true),
  medyan('Medyan', true),
  mod('En sık değer (mod)', false);

  final String ad;
  final bool sayisalGerekir;
  const Doldurma(this.ad, this.sayisalGerekir);
}

/// Eksik değerleri doldurur; doldurulan değer döner. Sayısal yöntemde sütun sayısal olmalı.
({Veri veri, Object deger}) eksikDoldur(Veri v, String sutun, Doldurma y) {
  final h = hizala(v);
  final s = h[sutun]!;
  final dolu = s.where((e) => !eksikMi(e)).toList();
  if (dolu.isEmpty) throw const FormatException('Sütunda dolu değer yok');
  final Object deger;
  if (y.sayisalGerekir) {
    if (!sayisalMi(s)) throw FormatException('${y.ad} için sütun sayısal olmalı');
    final x = [for (final e in dolu) sayiya(e)!]..sort();
    deger = y == Doldurma.ortalama ? x.reduce((a, b) => a + b) / x.length : yuzdelik(x, 50);
  } else {
    final sayac = <Object, int>{};
    for (final e in dolu) {
      sayac[e] = (sayac[e] ?? 0) + 1;
    }
    // Eşitlikte ilk görülen değer: sonuç her seferinde aynı olsun.
    deger = sayac.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
  return (veri: {...h, sutun: [for (final e in s) eksikMi(e) ? deger : e]}, deger: deger);
}

/// Tukey ölçütü: [Q1 − k·IQR, Q3 + k·IQR] dışındaki satırlar (kutu grafiğiyle aynı çeyrekler).
({List<int> satirlar, double alt, double ust}) aykirilar(Veri v, String sutun, {double k = 1.5}) {
  final s = v[sutun]!;
  if (!sayisalMi(s)) throw const FormatException('Aykırı değer için sütun sayısal olmalı');
  final x = [for (final e in s) ?sayiya(e)]..sort();
  if (x.length < 4) throw const FormatException('Aykırı değer için en az 4 sayısal değer gerekli');
  final q1 = yuzdelik(x, 25), q3 = yuzdelik(x, 75), iqr = q3 - q1;
  final alt = q1 - k * iqr, ust = q3 + k * iqr;
  return (
    satirlar: [
      for (var i = 0; i < s.length; i++)
        if (sayiya(s[i]) case final d? when d < alt || d > ust) i,
    ],
    alt: alt,
    ust: ust,
  );
}

/// Seçili satırlardaki değeri eksik yapar (satırın diğer sütunları kalır).
Veri eksikYap(Veri v, String sutun, Set<int> satirlar) {
  final s = v[sutun]!;
  return {...v, sutun: [for (var i = 0; i < s.length; i++) satirlar.contains(i) ? null : s[i]]};
}

enum Kosul {
  kucuk('<', true),
  kucukEsit('≤', true),
  esit('=', false),
  esitDegil('≠', false),
  buyukEsit('≥', true),
  buyuk('>', true),
  icerir('içerir', false);

  final String simge;
  final bool sayisalGerekir;
  const Kosul(this.simge, this.sayisalGerekir);
}

/// Koşulu sağlayan satırları tutar. Eksik değerler hiçbir koşulu sağlamaz.
/// Sayısal sütunda = ve ≠ sayı olarak karşılaştırır (2 = 2.0).
Veri filtrele(Veri v, String sutun, Kosul k, String deger) {
  final h = hizala(v);
  final s = h[sutun]!;
  final sayisal = sayisalMi(s);
  final hedef = sayiya(deger.replaceAll(',', '.'));
  if ((k.sayisalGerekir || (sayisal && k != Kosul.icerir)) && hedef == null) {
    throw FormatException('"$deger" bir sayı değil');
  }
  if (k.sayisalGerekir && !sayisal) throw FormatException('${k.simge} için sütun sayısal olmalı');
  bool uyar(Object? e) {
    if (eksikMi(e)) return false;
    if (k == Kosul.icerir) return '$e'.toLowerCase().contains(deger.toLowerCase());
    if (!sayisal) return (k == Kosul.esit) == ('$e'.trim() == deger.trim());
    final d = sayiya(e)!, t = hedef!;
    return switch (k) {
      Kosul.kucuk => d < t,
      Kosul.kucukEsit => d <= t,
      Kosul.esit => d == t,
      Kosul.esitDegil => d != t,
      Kosul.buyukEsit => d >= t,
      Kosul.buyuk => d > t,
      Kosul.icerir => false,
    };
  }

  return _satirSec(h, (i, _) => uyar(s[i]));
}

/// Satırları bir sütuna göre sıralar (kararlı; eksikler her zaman sonda).
Veri sirala(Veri v, String sutun, {bool artan = true}) {
  final h = hizala(v);
  final s = h[sutun]!;
  final sayisal = sayisalMi(s);
  int kars(int a, int b) {
    final x = s[a], y = s[b];
    if (eksikMi(x) || eksikMi(y)) return (eksikMi(x) ? 1 : 0) - (eksikMi(y) ? 1 : 0);
    final r = sayisal ? sayiya(x)!.compareTo(sayiya(y)!) : '$x'.compareTo('$y');
    return artan ? r : -r;
  }

  final sira = List.generate(s.length, (i) => i);
  // Dart'ın sort'u kararlı değil; eşitlikte özgün sıra korunsun.
  sira.sort((a, b) {
    final r = kars(a, b);
    return r != 0 ? r : a - b;
  });
  return {for (final MapEntry(:key, :value) in h.entries) key: [for (final i in sira) value[i]]};
}

enum Donusum {
  ln('ln(x)'),
  log10('log₁₀(x)'),
  karekok('√x'),
  kare('x²'),
  ters('1 / x'),
  z('z-puanı'),
  merkez('x − ortalama'),
  sira('Sıra (rank)');

  final String ad;
  const Donusum(this.ad);
}

/// Sütundan yeni sütun üretir. Tanımsız sonuçlar (ör. ln(0)) eksik olur; sayıları da döner.
({List<dynamic> degerler, int tanimsiz}) donustur(List<dynamic> s, Donusum d) {
  if (!sayisalMi(s)) throw const FormatException('Dönüştürme için sütun sayısal olmalı');
  final x = [for (final e in s) sayiya(e)];
  final dolu = x.whereType<double>().toList();
  final ort = dolu.reduce((a, b) => a + b) / dolu.length;
  final ss = dolu.length > 1
      ? math.sqrt(dolu.map((v) => (v - ort) * (v - ort)).reduce((a, b) => a + b) / (dolu.length - 1))
      : 0.0;
  if (d == Donusum.z && ss == 0) throw const FormatException('Standart sapma 0; z-puanı tanımsız');
  final siralar = d == Donusum.sira ? _siralar(dolu) : const <double, double>{};
  double? f(double v) => switch (d) {
        Donusum.ln => v > 0 ? math.log(v) : null,
        Donusum.log10 => v > 0 ? math.log(v) / math.ln10 : null,
        Donusum.karekok => v >= 0 ? math.sqrt(v) : null,
        Donusum.kare => v * v,
        Donusum.ters => v != 0 ? 1 / v : null,
        Donusum.z => (v - ort) / ss,
        Donusum.merkez => v - ort,
        Donusum.sira => siralar[v],
      };
  final sonuc = [for (final v in x) v == null ? null : f(v)];
  return (degerler: sonuc, tanimsiz: sonuc.where((e) => e == null).length - x.where((e) => e == null).length);
}

/// Ortalama sıra (eşit değerler sıraların ortalamasını alır; scipy.stats.rankdata "average").
Map<double, double> _siralar(List<double> x) {
  final s = [...x]..sort();
  final r = <double, double>{};
  for (var i = 0; i < s.length;) {
    var j = i;
    while (j + 1 < s.length && s[j + 1] == s[i]) {
      j++;
    }
    r[s[i]] = (i + j) / 2 + 1;
    i = j + 1;
  }
  return r;
}

enum Islem {
  topla('+'),
  cikar('−'),
  carp('×'),
  bol('÷');

  final String simge;
  const Islem(this.simge);
}

/// İki sütundan satır satır yeni sütun. Eksik ya da tanımsız (÷0) sonuç eksik olur.
List<dynamic> birlestir(Veri v, String a, Islem op, String b) {
  final h = hizala(v);
  if (!sayisalMi(h[a]!) || !sayisalMi(h[b]!)) throw const FormatException('İki sütun da sayısal olmalı');
  return [
    for (var i = 0; i < h[a]!.length; i++)
      if ((sayiya(h[a]![i]), sayiya(h[b]![i])) case (final x?, final y?))
        switch (op) {
          Islem.topla => x + y,
          Islem.cikar => x - y,
          Islem.carp => x * y,
          Islem.bol => y == 0 ? null : x / y,
        }
      else
        null,
  ];
}

/// Metin sütunu sayıya çevirir; çevrilemeyen dolu değerlerin sayısı da döner. Ondalık virgül kabul edilir.
({List<dynamic> degerler, int cevrilemeyen}) sayiyaCevir(List<dynamic> s) {
  num? cevir(Object e) {
    final d = sayiya(e is String ? e.replaceAll(',', '.') : e);
    return d != null && d == d.roundToDouble() && d.abs() < 1e15 ? d.toInt() : d;
  }

  final sonuc = [for (final e in s) eksikMi(e) ? null : cevir(e!)];
  return (degerler: sonuc, cevrilemeyen: sonuc.where((e) => e == null).length - s.where(eksikMi).length);
}

/// Sayıları kategori (metin) yapar: 1.0 → "1".
List<dynamic> metneCevir(List<dynamic> s) => [
      for (final e in s)
        if (eksikMi(e)) null else if (e is double && e == e.roundToDouble() && e.abs() < 1e15) '${e.toInt()}' else '$e',
    ];
