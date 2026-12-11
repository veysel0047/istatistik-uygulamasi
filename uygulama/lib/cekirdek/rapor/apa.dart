/// Analiz sonuçlarından APA 7 biçiminde Türkçe sonuç cümlesi ve tablo üretir.
/// Sonuç haritası sunucuyla aynı tutulduğu için (referans testleri) M, SS, n, etki büyüklüğü gibi
/// eksik değerler analiz anındaki veriden hesaplanır; rapor o anın anlık görüntüsü olarak saklanır.
library;

import 'dart:math' as math;

import '../hesap/analizler.dart' show Veri, sayiya;
import '../hesap/hesaplayicilar.dart' show cohenD, cramerV, kismiEtaKare;

class ApaTablo {
  final String baslik;
  final List<String> sutunlar;
  final List<List<String>> satirlar;
  final String? not;
  const ApaTablo({required this.baslik, required this.sutunlar, required this.satirlar, this.not});

  Map<String, dynamic> toJson() => {'baslik': baslik, 'sutunlar': sutunlar, 'satirlar': satirlar, 'not': not};
  ApaTablo.fromJson(Map<String, dynamic> j)
      : baslik = j['baslik'] as String,
        sutunlar = (j['sutunlar'] as List).cast<String>(),
        satirlar = [for (final s in j['satirlar'] as List) (s as List).cast<String>()],
        not = j['not'] as String?;
}

class ApaRaporu {
  final String baslik, metin;
  final ApaTablo? tablo;
  const ApaRaporu({required this.baslik, required this.metin, this.tablo});

  Map<String, dynamic> toJson() => {'baslik': baslik, 'metin': metin, 'tablo': tablo?.toJson()};

  /// Metindeki "{tablo}" yer tutucusu, raporda bu bölümün tablosuna verilen numarayla değişir.
  String metinNo(int tabloNo) => metin.replaceAll('{tablo}', '$tabloNo');

  ApaRaporu.fromJson(Map<String, dynamic> j)
      : baslik = j['baslik'] as String,
        metin = j['metin'] as String,
        tablo = j['tablo'] == null ? null : ApaTablo.fromJson(j['tablo'] as Map<String, dynamic>);
}

// ---------- sayı biçimleri (APA, Türkçe ondalık virgül) ----------

/// 2 ondalık, virgül, gerçek eksi işareti: 4.5 → "4,50", -1 → "−1,00".
String sayi(num v, [int basamak = 2]) {
  final s = v.abs().toStringAsFixed(basamak).replaceAll('.', ',');
  return v < 0 && s.replaceAll(RegExp('[0,]'), '').isNotEmpty ? '−$s' : s;
}

/// 1'i aşamayan değerler (p, r, η², V, R²) baştaki sıfır olmadan: 0.45 → ",45".
String sifirsiz(num v, [int basamak = 2]) => sayi(v, basamak).replaceFirstMapped(RegExp(r'^(−?)0,'), (m) => '${m[1]},');

/// "p = ,032" ya da "p < ,001".
String pDegeri(num p) => p < .001 ? 'p < ,001' : 'p = ${sifirsiz(p, 3)}';

/// Tam sayıysa ondalıksız, değilse 2 ondalık (Welch serbestlik derecesi gibi).
String sd(num v) => v == v.roundToDouble() ? '${v.round()}' : sayi(v);

// ---------- yardımcılar ----------

List<double> _sayilar(Veri veri, String s) => [for (final v in veri[s] ?? const []) ?sayiya(v)];

double _ort(List<double> x) => x.reduce((a, b) => a + b) / x.length;

double _ss(List<double> x) {
  final m = _ort(x);
  return math.sqrt(x.map((v) => (v - m) * (v - m)).reduce((a, b) => a + b) / (x.length - 1));
}

/// Satır satır iki sütunun da sayı olduğu çiftler (analizlerdeki eksiksiz satır kuralı).
(List<double>, List<double>) _ciftler(Veri veri, String a, String b) {
  final x = veri[a]!, y = veri[b]!;
  final xa = <double>[], yb = <double>[];
  for (var i = 0; i < math.min(x.length, y.length); i++) {
    final (p, q) = (sayiya(x[i]), sayiya(y[i]));
    if (p != null && q != null) {
      xa.add(p);
      yb.add(q);
    }
  }
  return (xa, yb);
}

double _d(Object? v) => (v as num).toDouble();
bool _anlamli(double p, double alfa) => p < alfa;
String _farkli(double p, double alfa) => _anlamli(p, alfa) ? 'anlamlı olarak farklıdır' : 'anlamlı olarak farklı değildir';

/// [sonuc] hesapla()'nın döndürdüğü harita, [p] analizin parametreleri, [veri] analiz anındaki veri.
ApaRaporu apaRaporu(String ad, String baslik, Veri veri, Map<String, dynamic> p, Map<String, dynamic> sonuc) {
  final alfa = ((p['alfa'] ?? .05) as num).toDouble();
  // Cümle çoğu zaman sütun adıyla başlar ("puan (M = …"); ilk harf büyütülür (Türkçe i → İ).
  ApaRaporu r(String metin, [ApaTablo? tablo]) => ApaRaporu(
        baslik: baslik,
        metin: metin.isEmpty ? metin : (metin[0] == 'i' ? 'İ' : metin[0].toUpperCase()) + metin.substring(1),
        tablo: tablo,
      );

  switch (ad) {
    case 'tanimlayici':
      final satirlar = [
        for (final s in sonuc['tablo'] as List)
          [
            s['sutun'] as String,
            '${s['n']}',
            for (final k in ['ortalama', 'std_sapma', 'medyan', 'min', 'maks', 'carpiklik', 'basiklik'])
              s[k] == null ? '–' : sayi(_d(s[k])),
          ],
      ];
      final ilk = (sonuc['tablo'] as List).first as Map;
      return r(
        // İkinci cümle sütun adıyla (küçük harfle) başlamasın: noktalı virgülle bağlanır.
        'Değişkenlere ilişkin betimsel istatistikler aşağıda verilmiştir (Tablo {tablo}); '
        '${ilk['sutun']} için ortalama M = ${sayi(_d(ilk['ortalama']))}, SS = ${sayi(_d(ilk['std_sapma']))} '
        '(n = ${ilk['n']}) bulunmuştur.',
        ApaTablo(
          baslik: 'Betimsel İstatistikler',
          sutunlar: ['Değişken', 'n', 'M', 'SS', 'Mdn', 'Min', 'Maks', 'Çarpıklık', 'Basıklık'],
          satirlar: satirlar,
        ),
      );

    case 'normallik':
      final s = p['sutun'] as String, n = _sayilar(veri, s).length, pv = _d(sonuc['p']);
      return r('Shapiro-Wilk testine göre $s değişkeninin dağılımı normal dağılımdan anlamlı olarak '
          '${_anlamli(pv, alfa) ? 'sapmaktadır' : 'sapmamaktadır'}, W($n) = ${sayi(_d(sonuc['W']))}, ${pDegeri(pv)}.');

    case 't_tek':
      final s = p['sutun'] as String, x = _sayilar(veri, s), mu = _d(p['mu']), pv = _d(sonuc['p']);
      final m = _ort(x), ss = _ss(x);
      return r('$s (M = ${sayi(m)}, SS = ${sayi(ss)}) ortalaması ${sayi(mu)} değerinden ${_farkli(pv, alfa)}, '
          't(${sonuc['sd']}) = ${sayi(_d(sonuc['t']))}, ${pDegeri(pv)}, d = ${sayi((m - mu) / ss)}.');

    case 't_bagimsiz':
      final (s1, s2) = (p['sutun1'] as String, p['sutun2'] as String);
      final a = _sayilar(veri, s1), b = _sayilar(veri, s2), pv = _d(sonuc['p']);
      final va = math.pow(_ss(a), 2) / a.length, vb = math.pow(_ss(b), 2) / b.length;
      final sdw = (va + vb) * (va + vb) / (va * va / (a.length - 1) + vb * vb / (b.length - 1));
      final d = cohenD(_ort(a), _ss(a), a.length, _ort(b), _ss(b), b.length).d;
      return r(
        '$s1 (M = ${sayi(_ort(a))}, SS = ${sayi(_ss(a))}, n = ${a.length}) ile $s2 (M = ${sayi(_ort(b))}, '
        'SS = ${sayi(_ss(b))}, n = ${b.length}) ortalamaları ${_farkli(pv, alfa)}, '
        't(${sayi(sdw)}) = ${sayi(_d(sonuc['t']))}, ${pDegeri(pv)}, d = ${sayi(d)}. '
        'Varyansların eşitliği varsayılmamıştır (Welch t testi).',
      );

    case 't_eslestirilmis':
      final (s1, s2) = (p['sutun1'] as String, p['sutun2'] as String);
      final (a, b) = _ciftler(veri, s1, s2);
      final fark = [for (var i = 0; i < a.length; i++) a[i] - b[i]];
      final pv = _d(sonuc['p']);
      return r('$s1 (M = ${sayi(_ort(a))}, SS = ${sayi(_ss(a))}) ile $s2 (M = ${sayi(_ort(b))}, SS = ${sayi(_ss(b))}) '
          'ölçümlerinin ortalamaları ${_farkli(pv, alfa)}, t(${sonuc['sd']}) = ${sayi(_d(sonuc['t']))}, ${pDegeri(pv)}, '
          'dz = ${sayi(_ort(fark) / _ss(fark))}.');

    case 'anova':
      final gruplar = (p['sutunlar'] as List).cast<String>();
      final x = [for (final g in gruplar) _sayilar(veri, g)];
      final sd1 = gruplar.length - 1, sd2 = x.fold(0, (t, g) => t + g.length) - gruplar.length;
      final f = _d(sonuc['F']), pv = _d(sonuc['p']);
      return r(
        'Grup ortalamaları ${_farkli(pv, alfa)}, F($sd1, $sd2) = ${sayi(f)}, ${pDegeri(pv)}, '
        'η² = ${sifirsiz(kismiEtaKare(f, sd1.toDouble(), sd2.toDouble()))} (grup istatistikleri: Tablo {tablo}).'
        '${_anlamli(pv, alfa) ? ' Hangi grupların farklılaştığını belirlemek için çoklu karşılaştırma testi gerekir.' : ''}',
        ApaTablo(
          baslik: 'Gruplara Göre Betimsel İstatistikler',
          sutunlar: ['Grup', 'n', 'M', 'SS'],
          satirlar: [
            for (var i = 0; i < gruplar.length; i++) [gruplar[i], '${x[i].length}', sayi(_ort(x[i])), sayi(_ss(x[i]))],
          ],
        ),
      );

    case 'ki_kare':
      final t = sonuc['capraz_tablo'] as Map;
      final satirlar = (t['satirlar'] as List).cast<String>(), sutunlar = (t['sutunlar'] as List).cast<String>();
      final deger = [for (final s in t['degerler'] as List) (s as List).cast<num>()];
      final n = deger.fold<num>(0, (a, s) => a + s.fold<num>(0, (b, v) => b + v)).toInt();
      // Etki büyüklüğü düzeltmesiz χ²'den (Yates düzeltmesi yalnız testte kullanılır).
      final satirTop = [for (final s in deger) s.fold<num>(0, (a, v) => a + v)];
      final sutunTop = [for (var j = 0; j < sutunlar.length; j++) deger.fold<num>(0, (a, s) => a + s[j])];
      var ham = 0.0;
      for (var i = 0; i < satirlar.length; i++) {
        for (var j = 0; j < sutunlar.length; j++) {
          final e = satirTop[i] * sutunTop[j] / n;
          ham += (deger[i][j] - e) * (deger[i][j] - e) / e;
        }
      }
      final pv = _d(sonuc['p']), ikiyeIki = sonuc['sd'] == 1;
      return r(
        '${p['sutun1']} ile ${p['sutun2']} arasında anlamlı bir ilişki ${_anlamli(pv, alfa) ? 'bulunmuştur' : 'bulunmamıştır'}, '
        'χ²(${sonuc['sd']}, N = $n) = ${sayi(_d(sonuc['ki_kare']))}, ${pDegeri(pv)}, '
        'Cramér V = ${sifirsiz(cramerV(ham, n, satirlar.length, sutunlar.length))} (çapraz tablo: Tablo {tablo}).',
        ApaTablo(
          baslik: '${p['sutun1']} ve ${p['sutun2']} Çapraz Tablosu',
          sutunlar: ['${p['sutun1']}', ...sutunlar, 'Toplam'],
          satirlar: [
            for (var i = 0; i < satirlar.length; i++) [satirlar[i], for (final v in deger[i]) '$v', '${satirTop[i]}'],
            ['Toplam', for (final v in sutunTop) '$v', '$n'],
          ],
          not: ikiyeIki ? 'χ² değeri Yates süreklilik düzeltmesiyle hesaplanmıştır.' : null,
        ),
      );

    case 'korelasyon':
      final rv = _d(sonuc['r']), pv = _d(sonuc['p']), n = sonuc['n'] as int;
      final spearman = sonuc['yontem'] == 'spearman';
      final yon = rv >= 0 ? 'pozitif' : 'negatif';
      final guc = rv.abs() < .3 ? 'zayıf' : (rv.abs() < .5 ? 'orta düzeyde' : 'güçlü');
      return r(_anlamli(pv, alfa)
          ? '${p['x']} ile ${p['y']} arasında $yon yönde, $guc ve anlamlı bir ilişki bulunmuştur, '
              '${spearman ? 'rs' : 'r'}(${n - 2}) = ${sifirsiz(rv)}, ${pDegeri(pv)}.'
          : '${p['x']} ile ${p['y']} arasında anlamlı bir ilişki bulunmamıştır, '
              '${spearman ? 'rs' : 'r'}(${n - 2}) = ${sifirsiz(rv)}, ${pDegeri(pv)}.');

    case 'regresyon':
      final x = (p['x'] as List).cast<String>(), n = sonuc['n'] as int;
      final fp = _d(sonuc['F_p']);
      final k = sonuc['katsayilar'] as List;
      return r(
        '${x.join(', ')} değişken${x.length > 1 ? 'leri' : 'i'} ${p['y']} değişkenindeki varyansın '
        '${_anlamli(fp, alfa) ? 'anlamlı' : 'anlamlı olmayan'} bir kısmını açıklamıştır, '
        'R² = ${sifirsiz(_d(sonuc['r2']))}, düzeltilmiş R² = ${sifirsiz(_d(sonuc['duzeltilmis_r2']))}, '
        'F(${x.length}, ${n - x.length - 1}) = ${sayi(_d(sonuc['F']))}, ${pDegeri(fp)} (katsayılar: Tablo {tablo}).',
        ApaTablo(
          baslik: '${p['y']} Değişkenini Yordayan Regresyon Modeli',
          sutunlar: ['Değişken', 'B', 'SH', 't', 'p'],
          satirlar: [
            for (final s in k)
              [
                s['degisken'] == 'const' ? 'Sabit' : s['degisken'] as String,
                sayi(_d(s['katsayi'])),
                sayi(_d(s['std_hata'])),
                sayi(_d(s['t'])),
                _d(s['p']) < .001 ? '< ,001' : sifirsiz(_d(s['p']), 3),
              ],
          ],
          not: 'B = standartlaştırılmamış katsayı, SH = standart hata. N = $n.',
        ),
      );

    case 'histogram':
      final s = p['sutun'] as String, x = _sayilar(veri, s);
      return r('$s değişkeninin dağılımı histogramla gösterilmiştir (n = ${x.length}, '
          '${(sonuc['sayilar'] as List).length} eşit genişlikte aralık; M = ${sayi(_ort(x))}, SS = ${sayi(_ss(x))}).');

    case 'kutu':
      final kutular = sonuc['kutular'] as List;
      String aciklama(Map k) {
        final ayk = (k['aykirilar'] as List).length;
        return '${k['sutun']} için Mdn = ${sayi(_d(k['medyan']))} '
            '(ÇAA = ${sayi(_d(k['q3']) - _d(k['q1']))}${ayk > 0 ? '; $ayk olası aykırı değer' : ''})';
      }
      return r('Dağılımlar kutu grafiğiyle gösterilmiştir: ${[for (final k in kutular) aciklama(k as Map)].join('; ')}. '
          'Aykırı değerler 1,5·ÇAA ölçütüyle belirlenmiştir.');

    case 'sacilim':
      final (a, _) = _ciftler(veri, p['x'] as String, p['y'] as String);
      final b0 = _d(sonuc['kesisim']), b1 = _d(sonuc['egim']);
      return r('${p['x']} ile ${p['y']} arasındaki ilişki saçılım grafiğiyle gösterilmiştir (n = ${a.length}). '
          'En küçük kareler doğrusu ŷ = ${sayi(b0)} ${b1 < 0 ? '−' : '+'} ${sayi(b1.abs())}x biçimindedir.');
  }
  throw ArgumentError('Rapor şablonu yok: $ad');
}
