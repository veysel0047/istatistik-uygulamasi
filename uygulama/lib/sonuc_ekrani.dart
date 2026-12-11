import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'cekirdek/ayarlar/ayarlar.dart';

/// Sunucudan gelen sonucu gösterir: grafikler, tablolar ve tek tek değerler.
class SonucEkrani extends StatelessWidget {
  final String baslik;
  final Map<String, dynamic> sonuc;
  const SonucEkrani({super.key, required this.baslik, required this.sonuc});

  static const _etiket = {
    'n': 'n',
    'ortalama': 'Ortalama',
    'medyan': 'Medyan',
    'std_sapma': 'Standart sapma',
    'varyans': 'Varyans',
    'min': 'Min',
    'q1': '1. çeyrek (Q1)',
    'q3': '3. çeyrek (Q3)',
    'maks': 'Maks',
    'carpiklik': 'Çarpıklık',
    'basiklik': 'Basıklık',
    'sd': 'Serbestlik derecesi',
    'p': 'p değeri',
    'r2': 'R²',
    'duzeltilmis_r2': 'Düzeltilmiş R²',
    'F_p': 'F testi p',
    'ki_kare': 'Ki-kare (χ²)',
    'ortalama_fark': 'Ortalama fark',
    'ortalama1': '1. grup ortalaması',
    'ortalama2': '2. grup ortalaması',
    'yontem': 'Yöntem',
    'egim': 'Eğim',
    'kesisim': 'Kesişim',
  };

  static String bicim(dynamic v) {
    if (v == null) return '–';
    if (v is double) {
      // Seçilen basamakta sıfır görünecek kadar küçük sayılar bilimsel gösterimle yazılır.
      final basamak = Ayarlar.ornek.ondalik;
      if (v != 0 && v.abs() < math.pow(10, -basamak)) return v.toStringAsExponential(3);
      return v.toStringAsFixed(basamak).replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return v.toString();
  }

  @override
  Widget build(BuildContext context) {
    final govde = <Widget>[];
    final grafik = sonuc['grafik'];

    if (grafik == 'histogram') govde.add(_Histogram(sonuc));
    if (grafik == 'kutu') govde.add(_KutuGrafigi(sonuc));
    if (grafik == 'sacilim') govde.add(_Sacilim(sonuc));

    if (sonuc['yorum'] != null) {
      govde.add(Card(
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: Padding(padding: const EdgeInsets.all(16), child: Text(sonuc['yorum'] as String)),
      ));
    }

    // Tek değerler
    final tekler = sonuc.entries.where((e) => e.value is num || e.value is String).where((e) => e.key != 'yorum' && e.key != 'grafik');
    if (tekler.isNotEmpty) {
      govde.add(Card(
        child: Column(children: [
          for (final e in tekler)
            ListTile(dense: true, title: Text(_etiket[e.key] ?? e.key), trailing: Text(bicim(e.value))),
        ]),
      ));
    }

    // Grup ortalamaları (ANOVA)
    if (sonuc['ortalamalar'] is Map) {
      final m = sonuc['ortalamalar'] as Map;
      govde.add(_Tablo(baslik: 'Grup ortalamaları', satirlar: [
        ['Grup', 'Ortalama'],
        for (final e in m.entries) [e.key.toString(), bicim(e.value)],
      ]));
    }

    // Tanımlayıcı tablo
    if (sonuc['tablo'] is List) {
      for (final s in (sonuc['tablo'] as List).cast<Map<String, dynamic>>()) {
        govde.add(_Tablo(baslik: s['sutun'] as String, satirlar: [
          for (final e in s.entries.where((e) => e.key != 'sutun')) [_etiket[e.key] ?? e.key, bicim(e.value)],
        ]));
      }
    }

    // Regresyon katsayıları
    if (sonuc['katsayilar'] is List) {
      govde.add(_Tablo(baslik: 'Katsayılar', satirlar: [
        ['Değişken', 'Katsayı', 'Std. hata', 't', 'p'],
        for (final k in (sonuc['katsayilar'] as List).cast<Map<String, dynamic>>())
          [k['degisken'] == 'const' ? 'Sabit' : k['degisken'].toString(), bicim(k['katsayi']), bicim(k['std_hata']), bicim(k['t']), bicim(k['p'])],
      ]));
    }

    // Ki-kare çapraz tablo
    if (sonuc['capraz_tablo'] is Map) {
      final t = sonuc['capraz_tablo'] as Map<String, dynamic>;
      final sutunlar = (t['sutunlar'] as List).map((e) => e.toString()).toList();
      final satirlar = (t['satirlar'] as List).map((e) => e.toString()).toList();
      final degerler = t['degerler'] as List;
      govde.add(_Tablo(baslik: 'Çapraz tablo', satirlar: [
        ['', ...sutunlar],
        for (var i = 0; i < satirlar.length; i++) [satirlar[i], ...(degerler[i] as List).map(bicim)],
      ]));
    }

    return Scaffold(
      appBar: AppBar(title: Text(baslik)),
      body: ListView(padding: const EdgeInsets.all(12), children: govde),
    );
  }
}

class _Tablo extends StatelessWidget {
  final String baslik;
  final List<List<String>> satirlar;
  const _Tablo({required this.baslik, required this.satirlar});

  @override
  Widget build(BuildContext context) {
    final cok = satirlar.first.length > 2;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(baslik, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              children: [
                for (var i = 0; i < satirlar.length; i++)
                  TableRow(children: [
                    for (final h in satirlar[i])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(h, style: cok && i == 0 ? const TextStyle(fontWeight: FontWeight.bold) : null),
                      ),
                  ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _Histogram extends StatelessWidget {
  final Map<String, dynamic> s;
  const _Histogram(this.s);

  @override
  Widget build(BuildContext context) {
    final sayilar = (s['sayilar'] as List).cast<num>();
    final sinir = (s['sinirlar'] as List).map((e) => (e as num).toDouble()).toList();
    final renk = Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: SizedBox(
          height: 260,
          child: BarChart(BarChartData(
            barGroups: [
              for (var i = 0; i < sayilar.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(toY: sayilar[i].toDouble(), color: renk, width: 200 / sayilar.length, borderRadius: BorderRadius.zero),
                ]),
            ],
            gridData: const FlGridData(drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            // Dokunulan çubuğun aralığı ve sayısı
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => Theme.of(context).colorScheme.inverseSurface,
                getTooltipItem: (grup, _, cubuk, _) => BarTooltipItem(
                  '${SonucEkrani.bicim(sinir[grup.x])} – ${SonucEkrani.bicim(sinir[grup.x + 1])}\n${cubuk.toY.toInt()} değer',
                  TextStyle(color: Theme.of(context).colorScheme.onInverseSurface),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              // Sayımlar tam sayıdır; "1.5" gibi ara etiketler gösterilmez.
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  getTitlesWidget: (v, m) => v == v.roundToDouble()
                      ? SideTitleWidget(meta: m, child: Text(v.toInt().toString(), style: const TextStyle(fontSize: 12)))
                      : const SizedBox(),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (v, m) {
                    final i = v.toInt();
                    if (i % math.max(1, (sayilar.length / 5).ceil()) != 0) return const SizedBox();
                    return Text(SonucEkrani.bicim((sinir[i] + sinir[i + 1]) / 2), style: const TextStyle(fontSize: 10));
                  },
                ),
              ),
            ),
          )),
        ),
      ),
    );
  }
}

class _Sacilim extends StatelessWidget {
  final Map<String, dynamic> s;
  const _Sacilim(this.s);

  @override
  Widget build(BuildContext context) {
    final noktalar = (s['noktalar'] as List)
        .map((p) => FlSpot(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList();
    final xs = noktalar.map((p) => p.x);
    final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
    final ys = noktalar.map((p) => p.y);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    // Uçtaki noktalar kenarda yarım kırpılmasın diye %5 pay.
    double pay(double lo, double hi) => hi > lo ? (hi - lo) * .05 : 1;
    final egim = (s['egim'] as num).toDouble(), kes = (s['kesisim'] as num).toDouble();
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: SizedBox(
          height: 280,
          child: LineChart(LineChartData(
            lineBarsData: [
              LineChartBarData(
                show: Ayarlar.ornek.regresyonCizgisi,
                spots: [FlSpot(minX, egim * minX + kes), FlSpot(maxX, egim * maxX + kes)],
                color: cs.tertiary,
                barWidth: 2,
                dotData: const FlDotData(show: false),
              ),
              LineChartBarData(
                spots: noktalar..sort((a, b) => a.x.compareTo(b.x)),
                barWidth: 0,
                color: Colors.transparent,
                dotData: FlDotData(
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 4, color: cs.primary, strokeWidth: 0),
                ),
              ),
            ],
            minX: minX - pay(minX, maxX),
            maxX: maxX + pay(minX, maxX),
            minY: minY - pay(minY, maxY),
            maxY: maxY + pay(minY, maxY),
            clipData: const FlClipData.all(),
            borderData: FlBorderData(show: false),
            // Uçtaki ara değer etiketleri ("53.2") yuvarlak etiketlerin üstüne biniyordu.
            titlesData: const FlTitlesData(
              topTitles: AxisTitles(),
              rightTitles: AxisTitles(),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, minIncluded: false, maxIncluded: false)),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, minIncluded: false, maxIncluded: false)),
            ),
            // Dokununca yalnız noktanın (x, y) değeri gösterilir; regresyon doğrusu için ipucu yok.
            lineTouchData: LineTouchData(
              getTouchedSpotIndicator: (cizgi, siralar) =>
                  cizgi.barWidth == 0 ? defaultTouchedIndicators(cizgi, siralar) : [for (final _ in siralar) null],
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => cs.inverseSurface,
                getTooltipItems: (dokunulan) => [
                  for (final n in dokunulan)
                    n.barIndex == 1
                        ? LineTooltipItem('(${SonucEkrani.bicim(n.x)}, ${SonucEkrani.bicim(n.y)})',
                            TextStyle(color: cs.onInverseSurface))
                        : null,
                ],
              ),
            ),
          )),
        ),
      ),
    );
  }
}

class _KutuGrafigi extends StatelessWidget {
  final Map<String, dynamic> s;
  const _KutuGrafigi(this.s);

  @override
  Widget build(BuildContext context) {
    final kutular = (s['kutular'] as List).cast<Map<String, dynamic>>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 280,
          child: CustomPaint(
            painter: _KutuBoyaci(kutular, Theme.of(context).colorScheme, Theme.of(context).textTheme.bodySmall!),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _KutuBoyaci extends CustomPainter {
  final List<Map<String, dynamic>> kutular;
  final ColorScheme cs;
  final TextStyle yazi;
  _KutuBoyaci(this.kutular, this.cs, this.yazi);

  double _d(dynamic v) => (v as num).toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final tum = <double>[
      for (final k in kutular) ...[_d(k['alt_biyik']), _d(k['ust_biyik']), ...(k['aykirilar'] as List).map(_d)]
    ];
    var lo = tum.reduce(math.min), hi = tum.reduce(math.max);
    if (hi == lo) {
      hi += 1;
      lo -= 1;
    }
    const alt = 24.0;
    double y(double v) => (size.height - alt) * (1 - (v - lo) / (hi - lo));
    final cizgi = Paint()
      ..color = cs.onSurface
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final dolgu = Paint()..color = cs.primaryContainer;
    final genislik = size.width / kutular.length;

    for (var i = 0; i < kutular.length; i++) {
      final k = kutular[i];
      final cx = genislik * (i + .5), w = math.min(60.0, genislik * .5);
      final kutu = Rect.fromLTRB(cx - w / 2, y(_d(k['q3'])), cx + w / 2, y(_d(k['q1'])));
      canvas.drawLine(Offset(cx, y(_d(k['ust_biyik']))), Offset(cx, kutu.top), cizgi);
      canvas.drawLine(Offset(cx, kutu.bottom), Offset(cx, y(_d(k['alt_biyik']))), cizgi);
      for (final b in [k['ust_biyik'], k['alt_biyik']]) {
        canvas.drawLine(Offset(cx - w / 4, y(_d(b))), Offset(cx + w / 4, y(_d(b))), cizgi);
      }
      canvas.drawRect(kutu, dolgu);
      canvas.drawRect(kutu, cizgi);
      canvas.drawLine(Offset(kutu.left, y(_d(k['medyan']))), Offset(kutu.right, y(_d(k['medyan']))),
          cizgi..strokeWidth = 2.5);
      cizgi.strokeWidth = 1.5;
      for (final a in (k['aykirilar'] as List)) {
        canvas.drawCircle(Offset(cx, y(_d(a))), 3, Paint()..color = cs.error);
      }
      final tp = TextPainter(text: TextSpan(text: k['sutun'] as String, style: yazi), textDirection: TextDirection.ltr)
        ..layout(maxWidth: genislik);
      tp.paint(canvas, Offset(cx - tp.width / 2, size.height - alt + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _KutuBoyaci old) => old.kutular != kutular;
}
