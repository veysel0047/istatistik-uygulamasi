/// R ve Python Kod Laboratuvarı (plan K3): seçilen analiz ve sütunlar için çalışır R, Python ve SPSS
/// sözdizimi üretir. Kod telefonda çalıştırılmaz; kullanıcı kopyalayıp kendi ortamında çalıştırır.
/// Kodlar uygulamanın veri düzenini izler: her sütun bir değişken; ANOVA ve iki örneklem testlerinde her sütun bir grup.
library;

import 'dart:convert';

enum Dil { r, python, spss }

extension DilAdi on Dil {
  String get ad => switch (this) { Dil.r => 'R', Dil.python => 'Python', Dil.spss => 'SPSS' };
}

/// tur: 'sutun', 'sutunlar' ya da 'sayi'.
typedef KodParametresi = ({String ad, String baslik, String tur, num? varsayilan});

class KodSablonu {
  final String kimlik, baslik, kategori;
  final List<KodParametresi> parametreler;

  /// Uygulamada karşılığı olan analiz (sonuçlar karşılaştırılabilir); yoksa null.
  final String? analiz;
  final String Function(KodDegerleri) r, py, spss;
  final bool grafik, statsmodels, scipy;

  const KodSablonu(
    this.kimlik,
    this.baslik,
    this.kategori,
    this.parametreler, {
    required this.r,
    required this.py,
    required this.spss,
    this.analiz,
    this.grafik = false,
    this.statsmodels = false,
    this.scipy = true,
  });

  /// [degerler]: sütun → `String`, sütunlar → `List<String>`, sayı → `num`. [dosya]: kodun okuyacağı CSV.
  String uret(Dil dil, Map<String, Object> degerler, {String dosya = 'veri.csv'}) {
    final p = KodDegerleri(degerler);
    final q = jsonEncode(dosya);
    return switch (dil) {
      Dil.r => '# $baslik\nveri <- read.csv($q, fileEncoding = "UTF-8", check.names = FALSE)\n\n${r(p)}\n',
      Dil.python => [
          '# $baslik',
          'import pandas as pd',
          if (scipy) 'from scipy import stats',
          if (statsmodels) 'import statsmodels.api as sm',
          if (grafik) 'import matplotlib.pyplot as plt',
          '',
          'veri = pd.read_csv($q)',
          '',
          py(p),
          '',
        ].join('\n'),
      Dil.spss => '* $baslik.\n* Önce $dosya dosyasını File > Import Data > CSV Data ile aç.\n\n${spss(p)}\n',
    };
  }
}

/// Şablonların parametre okuyucusu; adlar dile göre tırnaklanır.
class KodDegerleri {
  final Map<String, Object> d;
  KodDegerleri(this.d);
  String s(String ad) => d[ad] as String;
  List<String> l(String ad) => (d[ad] as List).cast<String>();
  String n(String ad) => _sayi(d[ad] as num);

  /// R ve Python dizgesi (JSON kaçışları iki dilde de geçerli).
  String q(String ad) => jsonEncode(s(ad));
  String ql(String ad) => l(ad).map(jsonEncode).join(', ');

  /// R formülünde ad: ters tırnakla her ad geçerli olur.
  String f(String ad) => '`${s(ad).replaceAll('`', r'\`')}`';
  String fl(String ad) => l(ad).map((v) => '`${v.replaceAll('`', r'\`')}`').join(' + ');

  /// SPSS değişken listesi.
  String v(String ad) => s(ad);
  String vl(String ad) => l(ad).join(' ');
}

String _sayi(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

const _s = (ad: 'sutun', baslik: 'Sütun', tur: 'sutun', varsayilan: null);
const _s1 = (ad: 'sutun1', baslik: '1. sütun', tur: 'sutun', varsayilan: null);
const _s2 = (ad: 'sutun2', baslik: '2. sütun', tur: 'sutun', varsayilan: null);
const _gruplar = (ad: 'sutunlar', baslik: 'Gruplar (her sütun bir grup)', tur: 'sutunlar', varsayilan: null);
const _mu = (ad: 'mu', baslik: 'Karşılaştırma değeri', tur: 'sayi', varsayilan: 0);
const _x = (ad: 'x', baslik: 'X', tur: 'sutun', varsayilan: null);
const _y = (ad: 'y', baslik: 'Y', tur: 'sutun', varsayilan: null);

/// SPSS'te bağımsız grup testleri uzun biçim ister: sütunlar tek ölçüm sütununa ve grup numarasına çevrilir.
String _uzun(String sutunlar) => '* Her sütun bir grup: uzun biçime çevir (grup = 1, 2, …).\n'
    'VARSTOCASES /MAKE deger FROM $sutunlar /INDEX=grup.\n';

/// Grup karşılaştırması için Python'da sütunlardan eksiksiz listeler.
String _pyGruplar(KodDegerleri p) => 'gruplar = [veri[s].dropna() for s in [${p.ql('sutunlar')}]]';

/// R'de sütunları uzun biçime (values, ind) çevirir.
String _rUzun(KodDegerleri p) => 'uzun <- na.omit(stack(veri[c(${p.ql('sutunlar')})]))';

final List<KodSablonu> kodSablonlari = [
  KodSablonu('tanimlayici', 'Tanımlayıcı istatistik', 'Betimsel', [(ad: 'sutunlar', baslik: 'Sütunlar', tur: 'sutunlar', varsayilan: null)],
      analiz: 'tanimlayici',
      r: (p) => 'for (s in c(${p.ql('sutunlar')})) {\n'
          '  x <- na.omit(veri[[s]])\n'
          '  cat(s, ": n =", length(x), " ortalama =", mean(x), " medyan =", median(x),\n'
          '      " ss =", sd(x), " min =", min(x), " maks =", max(x), "\\n")\n'
          '  print(quantile(x, c(.25, .75)))\n'
          '}',
      py: (p) => 'for s in [${p.ql('sutunlar')}]:\n'
          '    x = veri[s].dropna()\n'
          '    print(s, "n =", len(x), "ortalama =", x.mean(), "medyan =", x.median(), "ss =", x.std(),\n'
          '          "min =", x.min(), "maks =", x.max(), "çarpıklık =", stats.skew(x, bias=False), "basıklık =", stats.kurtosis(x, bias=False))',
      spss: (p) => 'DESCRIPTIVES VARIABLES=${p.vl('sutunlar')}\n  /STATISTICS=MEAN STDDEV MIN MAX SKEWNESS KURTOSIS.\n'
          'EXAMINE VARIABLES=${p.vl('sutunlar')}\n  /PLOT NONE\n  /STATISTICS DESCRIPTIVES.'),
  KodSablonu('frekans', 'Frekans ve yüzde tablosu', 'Betimsel', [_s],
      scipy: false,
      r: (p) => 'tablo <- table(veri[[${p.q('sutun')}]], useNA = "ifany")\nprint(tablo)\nprint(round(100 * prop.table(tablo), 1))',
      py: (p) => 'print(veri[${p.q('sutun')}].value_counts(dropna=False))\n'
          'print((100 * veri[${p.q('sutun')}].value_counts(normalize=True, dropna=False)).round(1))',
      spss: (p) => 'FREQUENCIES VARIABLES=${p.v('sutun')}.'),
  KodSablonu('normallik', 'Normallik testi (Shapiro-Wilk)', 'Betimsel', [_s],
      analiz: 'normallik',
      r: (p) => 'shapiro.test(veri[[${p.q('sutun')}]])',
      py: (p) => 'print(stats.shapiro(veri[${p.q('sutun')}].dropna()))',
      spss: (p) => 'EXAMINE VARIABLES=${p.v('sutun')}\n  /PLOT NPPLOT.'),
  KodSablonu('t_tek', 'Tek örneklem t testi', 'Parametrik testler', [_s, _mu],
      analiz: 't_tek',
      r: (p) => 't.test(veri[[${p.q('sutun')}]], mu = ${p.n('mu')})',
      py: (p) => 'print(stats.ttest_1samp(veri[${p.q('sutun')}].dropna(), popmean=${p.n('mu')}))',
      spss: (p) => 'T-TEST\n  /TESTVAL=${p.n('mu')}\n  /VARIABLES=${p.v('sutun')}.'),
  KodSablonu('t_bagimsiz', 'Bağımsız iki örneklem t testi (Welch)', 'Parametrik testler', [_s1, _s2],
      analiz: 't_bagimsiz',
      r: (p) => 't.test(veri[[${p.q('sutun1')}]], veri[[${p.q('sutun2')}]])  # Welch varsayılan',
      py: (p) => 'print(stats.ttest_ind(veri[${p.q('sutun1')}].dropna(), veri[${p.q('sutun2')}].dropna(), equal_var=False))',
      spss: (p) => '${_uzun('${p.v('sutun1')} ${p.v('sutun2')}')}T-TEST GROUPS=grup(1 2)\n  /VARIABLES=deger.'),
  KodSablonu('t_eslestirilmis', 'Eşleştirilmiş t testi', 'Parametrik testler', [_s1, _s2],
      analiz: 't_eslestirilmis',
      r: (p) => 't.test(veri[[${p.q('sutun1')}]], veri[[${p.q('sutun2')}]], paired = TRUE)',
      py: (p) => 'cift = veri[[${p.q('sutun1')}, ${p.q('sutun2')}]].dropna()\n'
          'print(stats.ttest_rel(cift[${p.q('sutun1')}], cift[${p.q('sutun2')}]))',
      spss: (p) => 'T-TEST PAIRS=${p.v('sutun1')} WITH ${p.v('sutun2')} (PAIRED).'),
  KodSablonu('anova', 'Tek yönlü ANOVA', 'Parametrik testler', [_gruplar],
      analiz: 'anova',
      r: (p) => '${_rUzun(p)}\nmodel <- aov(values ~ ind, data = uzun)\nsummary(model)\nTukeyHSD(model)',
      py: (p) => '${_pyGruplar(p)}\nprint(stats.f_oneway(*gruplar))',
      spss: (p) => '${_uzun(p.vl('sutunlar'))}ONEWAY deger BY grup\n  /STATISTICS DESCRIPTIVES\n  /POSTHOC=TUKEY ALPHA(0.05).'),
  KodSablonu('pearson', 'Pearson korelasyonu', 'İlişki ve regresyon', [_x, _y],
      analiz: 'korelasyon',
      r: (p) => 'cor.test(veri[[${p.q('x')}]], veri[[${p.q('y')}]], method = "pearson")',
      py: (p) => 'cift = veri[[${p.q('x')}, ${p.q('y')}]].dropna()\nprint(stats.pearsonr(cift[${p.q('x')}], cift[${p.q('y')}]))',
      spss: (p) => 'CORRELATIONS\n  /VARIABLES=${p.v('x')} ${p.v('y')}.'),
  KodSablonu('spearman', 'Spearman sıra korelasyonu', 'İlişki ve regresyon', [_x, _y],
      analiz: 'korelasyon',
      r: (p) => 'cor.test(veri[[${p.q('x')}]], veri[[${p.q('y')}]], method = "spearman")',
      py: (p) => 'cift = veri[[${p.q('x')}, ${p.q('y')}]].dropna()\nprint(stats.spearmanr(cift[${p.q('x')}], cift[${p.q('y')}]))',
      spss: (p) => 'NONPAR CORR\n  /VARIABLES=${p.v('x')} ${p.v('y')}\n  /PRINT=SPEARMAN.'),
  KodSablonu('ki_kare', 'Ki-kare bağımsızlık testi', 'İlişki ve regresyon', [_s1, _s2],
      analiz: 'ki_kare',
      r: (p) => 'tablo <- table(veri[[${p.q('sutun1')}]], veri[[${p.q('sutun2')}]])\nprint(tablo)\n'
          'chisq.test(tablo)  # 2x2 tabloda Yates düzeltmesi',
      py: (p) => 'tablo = pd.crosstab(veri[${p.q('sutun1')}], veri[${p.q('sutun2')}])\nprint(tablo)\n'
          'print(stats.chi2_contingency(tablo))  # 2x2 tabloda Yates düzeltmesi',
      spss: (p) => 'CROSSTABS\n  /TABLES=${p.v('sutun1')} BY ${p.v('sutun2')}\n  /STATISTICS=CHISQ PHI\n  /CELLS=COUNT EXPECTED.'),
  KodSablonu('regresyon', 'Doğrusal regresyon', 'İlişki ve regresyon',
      [(ad: 'y', baslik: 'Bağımlı (Y)', tur: 'sutun', varsayilan: null), (ad: 'xler', baslik: 'Bağımsız (X)', tur: 'sutunlar', varsayilan: null)],
      analiz: 'regresyon',
      statsmodels: true,
      scipy: false,
      r: (p) => 'model <- lm(${p.f('y')} ~ ${p.fl('xler')}, data = veri)\nsummary(model)',
      py: (p) => 'd = veri[[${p.q('y')}, ${p.ql('xler')}]].dropna()\n'
          'model = sm.OLS(d[${p.q('y')}], sm.add_constant(d[[${p.ql('xler')}]])).fit()\nprint(model.summary())',
      spss: (p) => 'REGRESSION\n  /STATISTICS COEFF OUTS R ANOVA\n  /DEPENDENT ${p.v('y')}\n  /METHOD=ENTER ${p.vl('xler')}.'),
  KodSablonu('lojistik', 'Lojistik regresyon', 'İlişki ve regresyon',
      [(ad: 'y', baslik: 'Sonuç (0/1)', tur: 'sutun', varsayilan: null), (ad: 'xler', baslik: 'Bağımsız (X)', tur: 'sutunlar', varsayilan: null)],
      statsmodels: true,
      scipy: false,
      r: (p) => 'model <- glm(${p.f('y')} ~ ${p.fl('xler')}, data = veri, family = binomial)\nsummary(model)\n'
          'exp(coef(model))  # odds oranları',
      py: (p) => '# Sonuç sütunu 0 ve 1 olmalı.\nd = veri[[${p.q('y')}, ${p.ql('xler')}]].dropna()\n'
          'model = sm.Logit(d[${p.q('y')}], sm.add_constant(d[[${p.ql('xler')}]])).fit()\nprint(model.summary())',
      spss: (p) => 'LOGISTIC REGRESSION VARIABLES ${p.v('y')}\n  /METHOD=ENTER ${p.vl('xler')}.'),
  KodSablonu('wilcoxon_tek', 'Tek örneklem Wilcoxon işaretli sıralar', 'Parametrik olmayan testler', [_s, _mu],
      r: (p) => 'wilcox.test(veri[[${p.q('sutun')}]], mu = ${p.n('mu')})',
      py: (p) => 'print(stats.wilcoxon(veri[${p.q('sutun')}].dropna() - ${p.n('mu')}))',
      spss: (p) => 'NPTESTS\n  /ONESAMPLE TEST (${p.v('sutun')}) WILCOXON(TESTVALUE=${p.n('mu')}).'),
  KodSablonu('mann_whitney', 'Mann-Whitney U testi', 'Parametrik olmayan testler', [_s1, _s2],
      r: (p) => 'wilcox.test(veri[[${p.q('sutun1')}]], veri[[${p.q('sutun2')}]])',
      py: (p) => 'print(stats.mannwhitneyu(veri[${p.q('sutun1')}].dropna(), veri[${p.q('sutun2')}].dropna(), '
          'alternative="two-sided"))',
      spss: (p) => '${_uzun('${p.v('sutun1')} ${p.v('sutun2')}')}NPAR TESTS\n  /M-W=deger BY grup(1 2).'),
  KodSablonu('wilcoxon', 'Wilcoxon işaretli sıralar (eşleştirilmiş)', 'Parametrik olmayan testler', [_s1, _s2],
      r: (p) => 'wilcox.test(veri[[${p.q('sutun1')}]], veri[[${p.q('sutun2')}]], paired = TRUE)',
      py: (p) => 'cift = veri[[${p.q('sutun1')}, ${p.q('sutun2')}]].dropna()\n'
          'print(stats.wilcoxon(cift[${p.q('sutun1')}], cift[${p.q('sutun2')}]))',
      spss: (p) => 'NPAR TESTS\n  /WILCOXON=${p.v('sutun1')} WITH ${p.v('sutun2')} (PAIRED).'),
  KodSablonu('kruskal_wallis', 'Kruskal-Wallis testi', 'Parametrik olmayan testler', [_gruplar],
      r: (p) => '${_rUzun(p)}\nkruskal.test(values ~ ind, data = uzun)',
      py: (p) => '${_pyGruplar(p)}\nprint(stats.kruskal(*gruplar))',
      spss: (p) => '${_uzun(p.vl('sutunlar'))}NPAR TESTS\n  /K-W=deger BY grup(1 ${p.l('sutunlar').length}).'),
  KodSablonu('histogram', 'Histogram', 'Grafikler',
      [_s, (ad: 'kutu_sayisi', baslik: 'Aralık sayısı', tur: 'sayi', varsayilan: 10)],
      analiz: 'histogram',
      grafik: true,
      scipy: false,
      r: (p) => 'x <- na.omit(veri[[${p.q('sutun')}]])\n'
          'hist(x, breaks = seq(min(x), max(x), length.out = ${p.n('kutu_sayisi')} + 1), main = ${p.q('sutun')}, xlab = ${p.q('sutun')})',
      py: (p) => 'plt.hist(veri[${p.q('sutun')}].dropna(), bins=${p.n('kutu_sayisi')}, edgecolor="white")\n'
          'plt.xlabel(${p.q('sutun')})\nplt.ylabel("Frekans")\nplt.show()',
      spss: (p) => 'GRAPH\n  /HISTOGRAM=${p.v('sutun')}.'),
  KodSablonu('kutu', 'Kutu grafiği', 'Grafikler', [(ad: 'sutunlar', baslik: 'Sütunlar', tur: 'sutunlar', varsayilan: null)],
      analiz: 'kutu',
      grafik: true,
      scipy: false,
      r: (p) => 'boxplot(veri[c(${p.ql('sutunlar')})])',
      py: (p) => 'plt.boxplot([veri[s].dropna() for s in [${p.ql('sutunlar')}]], tick_labels=[${p.ql('sutunlar')}])\nplt.show()',
      spss: (p) => 'EXAMINE VARIABLES=${p.vl('sutunlar')}\n  /PLOT=BOXPLOT\n  /COMPARE VARIABLES\n  /STATISTICS NONE.'),
  KodSablonu('sacilim', 'Saçılım grafiği ve regresyon doğrusu', 'Grafikler', [_x, _y],
      analiz: 'sacilim',
      grafik: true,
      scipy: false,
      r: (p) => 'plot(veri[[${p.q('x')}]], veri[[${p.q('y')}]], xlab = ${p.q('x')}, ylab = ${p.q('y')})\n'
          'abline(lm(veri[[${p.q('y')}]] ~ veri[[${p.q('x')}]]))',
      py: (p) => 'import numpy as np\n\ncift = veri[[${p.q('x')}, ${p.q('y')}]].dropna()\n'
          'egim, kesisim = np.polyfit(cift[${p.q('x')}], cift[${p.q('y')}], 1)\n'
          'plt.scatter(cift[${p.q('x')}], cift[${p.q('y')}])\n'
          'plt.plot(cift[${p.q('x')}], kesisim + egim * cift[${p.q('x')}])\n'
          'plt.xlabel(${p.q('x')})\nplt.ylabel(${p.q('y')})\nplt.show()',
      spss: (p) => 'GRAPH\n  /SCATTERPLOT(BIVAR)=${p.v('x')} WITH ${p.v('y')}.'),
];

KodSablonu? kodSablonu(String kimlik) => kodSablonlari.where((s) => s.kimlik == kimlik).firstOrNull;

/// Uygulamadaki veri → CSV (virgül ayırıcı, nokta ondalık, UTF-8; eksik değer boş hücre).
/// Üretilen kodlar bu dosyayı okur.
String csvYaz(Map<String, List<dynamic>> veri) {
  String hucre(Object? v) {
    if (v == null) return '';
    final s = v is double && v == v.roundToDouble() && v.abs() < 1e15 ? '${v.round()}' : '$v';
    return RegExp(r'[",\r\n]|^\s|\s$').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final adlar = veri.keys.toList();
  final satir = veri.values.fold(0, (m, l) => l.length > m ? l.length : m);
  return [
    adlar.map(hucre).join(','),
    for (var i = 0; i < satir; i++) [for (final a in adlar) hucre(i < veri[a]!.length ? veri[a]![i] : null)].join(','),
  ].join('\n');
}
