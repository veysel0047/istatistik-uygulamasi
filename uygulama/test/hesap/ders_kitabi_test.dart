import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';

/// Ders kitaplarında ve R belgelerinde yayımlanmış örneklerle bağımsız kontrol.
/// Beklenen değerler yayımlandıkları basamakla yazıldı; tolerans son basamağın yarısı kadar.
/// Kaynaklar: R `datasets` paketi (sleep, mtcars, PlantGrowth) ve `stats` yardım sayfalarındaki
/// t.test / cor.test / lm / aov / shapiro.test çıktıları; Agresti (2007), An Introduction to
/// Categorical Data Analysis, Tablo 2.5 (cinsiyet × parti, chisq.test örneği).
void main() {
  // Student (1908) uyku verisi: iki ilacın 10 hastada sağladığı ek uyku (saat).
  const sleep1 = [0.7, -1.6, -0.2, -1.2, -0.1, 3.4, 3.7, 0.8, 0.0, 2.0];
  const sleep2 = [1.9, 0.8, 1.1, 0.1, -0.1, 4.4, 5.5, 1.6, 4.6, 3.4];
  const mpg = [21, 21, 22.8, 21.4, 18.7, 18.1, 14.3, 24.4, 22.8, 19.2, 17.8, 16.4, 17.3, 15.2, 10.4, 10.4,
    14.7, 32.4, 30.4, 33.9, 21.5, 15.5, 15.2, 13.3, 19.2, 27.3, 26, 30.4, 15.8, 19.7, 15, 21.4];
  const wt = [2.62, 2.875, 2.32, 3.215, 3.44, 3.46, 3.57, 3.19, 3.15, 3.44, 3.44, 4.07, 3.73, 3.78, 5.25, 5.424,
    5.345, 2.2, 1.615, 1.835, 2.465, 3.52, 3.435, 3.84, 3.845, 1.935, 2.14, 1.513, 3.17, 2.77, 3.57, 2.78];
  final veri = <String, List<dynamic>>{
    'ilac1': sleep1, 'ilac2': sleep2, 'mpg': mpg, 'wt': wt,
    'ctrl': [4.17, 5.58, 5.18, 6.11, 4.50, 4.61, 5.17, 4.53, 5.33, 5.14],
    'trt1': [4.81, 4.17, 4.41, 3.59, 5.87, 3.83, 6.03, 4.89, 4.32, 4.69],
    'trt2': [6.31, 5.12, 5.54, 5.50, 5.37, 5.29, 4.92, 6.15, 5.80, 5.26],
  };
  Matcher yakin(double beklenen, double basamak) => closeTo(beklenen, basamak / 2 + 1e-12);

  test('sleep: eşleştirilmiş t-testi (R: t = -4.0621, df = 9, p = 0.002833)', () {
    final s = hesapla('t_eslestirilmis', veri, {'sutun1': 'ilac1', 'sutun2': 'ilac2'});
    expect(s['t'], yakin(-4.0621, 1e-4));
    expect(s['sd'], 9);
    expect(s['p'], yakin(0.002833, 1e-6));
    expect(s['ortalama_fark'], yakin(-1.58, 1e-2));
  });

  test('sleep: Welch t-testi (R: t = -1.8608, df = 17.776, p = 0.07939)', () {
    final s = hesapla('t_bagimsiz', veri, {'sutun1': 'ilac1', 'sutun2': 'ilac2'});
    expect(s['t'], yakin(-1.8608, 1e-4));
    expect(s['sd'], yakin(17.776, 1e-3));
    expect(s['p'], yakin(0.07939, 1e-5));
  });

  test('mtcars: mpg ~ wt korelasyonu (R: r = -0.8676594, p = 1.294e-10)', () {
    final s = hesapla('korelasyon', veri, {'x': 'mpg', 'y': 'wt'});
    expect(s['r'], yakin(-0.8676594, 1e-7));
    expect(s['p'], yakin(1.294e-10, 1e-13));
  });

  test('mtcars: lm(mpg ~ wt) ve confint (R: 37.2851, -5.3445, R² 0.7528, F 91.38)', () {
    final s = hesapla('regresyon', veri, {'y': 'mpg', 'x': ['wt']});
    final [sabit, egim] = (s['katsayilar'] as List).cast<Map<String, dynamic>>();
    expect(sabit['katsayi'], yakin(37.2851, 1e-4));
    expect(sabit['std_hata'], yakin(1.8776, 1e-4));
    expect(egim['katsayi'], yakin(-5.3445, 1e-4));
    expect(egim['std_hata'], yakin(0.5591, 1e-4));
    expect(sabit['alt_ga'], yakin(33.450500, 1e-6));
    expect(sabit['ust_ga'], yakin(41.119753, 1e-6));
    expect(egim['alt_ga'], yakin(-6.486308, 1e-6));
    expect(egim['ust_ga'], yakin(-4.202635, 1e-6));
    expect(s['r2'], yakin(0.7528, 1e-4));
    expect(s['duzeltilmis_r2'], yakin(0.7446, 1e-4));
    expect(s['F'], yakin(91.38, 1e-2));
    expect(s['F_p'], yakin(1.294e-10, 1e-13));
  });

  test('mtcars: mpg tanımlayıcı (SPSS: çarpıklık .672, basıklık -.022) ve Shapiro-Wilk (R: W = 0.94756, p = 0.1229)', () {
    final t = (hesapla('tanimlayici', veri, {'sutunlar': ['mpg']})['tablo'] as List).first as Map;
    expect(t['ortalama'], yakin(20.09062, 1e-5));
    expect(t['std_sapma'], yakin(6.026948, 1e-6));
    expect(t['carpiklik'], yakin(0.672, 1e-3));
    expect(t['basiklik'], yakin(-0.022, 1e-3));
    final n = hesapla('normallik', veri, {'sutun': 'mpg'});
    expect(n['W'], yakin(0.94756, 1e-5));
    expect(n['p'], yakin(0.1229, 1e-4));
  });

  test('PlantGrowth: tek yönlü ANOVA (R: F = 4.846, df 2 ve 27, p = 0.01591; KT 3.766 / 10.492)', () {
    final s = hesapla('anova', veri, {'sutunlar': ['ctrl', 'trt1', 'trt2']});
    expect(s['F'], yakin(4.846, 1e-3));
    expect(s['sd1'], 2);
    expect(s['sd2'], 27);
    expect(s['p'], yakin(0.01591, 1e-5));
    expect(s['eta_kare'], yakin(3.766 / (3.766 + 10.492), 1e-4));
  });

  test('Agresti Tablo 2.5: cinsiyet × parti (R chisq.test: X² = 30.07, df = 2, p = 2.954e-07)', () {
    const sayilar = {
      ('K', 'Demokrat'): 762, ('K', 'Bağımsız'): 327, ('K', 'Cumhuriyetçi'): 468,
      ('E', 'Demokrat'): 484, ('E', 'Bağımsız'): 239, ('E', 'Cumhuriyetçi'): 477,
    };
    final v = <String, List<dynamic>>{'cinsiyet': [], 'parti': []};
    for (final MapEntry(key: (c, p), value: n) in sayilar.entries) {
      v['cinsiyet']!.addAll(List.filled(n, c));
      v['parti']!.addAll(List.filled(n, p));
    }
    final s = hesapla('ki_kare', v, {'sutun1': 'cinsiyet', 'sutun2': 'parti'});
    expect(s['ki_kare'], yakin(30.07, 1e-2));
    expect(s['sd'], 2);
    expect(s['p'], yakin(2.954e-07, 1e-10));
    expect(s['duzeltme'], 'Yok');
    expect(s.containsKey('uyari'), isFalse);
  });
}
