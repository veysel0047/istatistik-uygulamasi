/// Histogram, kutu ve saçılım grafiklerinin çizimi. Sonuç ekranı varsayılan stille,
/// Grafik Stüdyosu kullanıcının seçtiği stille kullanır.
library;

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../sonuc_ekrani.dart' show SonucEkrani;
import '../ayarlar/ayarlar.dart';
import '../tasarim/tokenlar.dart';

/// Kullanıcının değiştirebildiği görünüm. Boş metinler gösterilmez; [renk] null ise temanın rengi.
@immutable
class GrafikStili {
  final String baslik, xAdi, yAdi;
  final Color? renk;

  /// Regresyon doğrusu ve kutu çizgilerinin kalınlığı.
  final double cizgi;
  final double nokta;
  final bool izgara, gosterge;

  /// null ise Ayarlar'daki "regresyon çizgisi" tercihi.
  final bool? regresyon;

  const GrafikStili({
    this.baslik = '',
    this.xAdi = '',
    this.yAdi = '',
    this.renk,
    this.cizgi = 1.5,
    this.nokta = 4,
    this.izgara = true,
    this.gosterge = false,
    this.regresyon,
  });

  GrafikStili copyWith({
    String? baslik,
    String? xAdi,
    String? yAdi,
    Color? Function()? renk,
    double? cizgi,
    double? nokta,
    bool? izgara,
    bool? gosterge,
    bool? regresyon,
  }) =>
      GrafikStili(
        baslik: baslik ?? this.baslik,
        xAdi: xAdi ?? this.xAdi,
        yAdi: yAdi ?? this.yAdi,
        renk: renk != null ? renk() : this.renk,
        cizgi: cizgi ?? this.cizgi,
        nokta: nokta ?? this.nokta,
        izgara: izgara ?? this.izgara,
        gosterge: gosterge ?? this.gosterge,
        regresyon: regresyon ?? this.regresyon,
      );

  bool get regresyonGoster => regresyon ?? Ayarlar.ornek.regresyonCizgisi;
}

/// Aralığı yaklaşık 6 parçaya bölen 1, 2, 2,5 ya da 5 × 10ⁿ adım.
double guzelAdim(double aralik) {
  final ham = aralik / 6, us = math.pow(10, (math.log(ham) / math.ln10).floor()).toDouble();
  return [1, 2, 2.5, 5, 10].map((m) => m * us).firstWhere((a) => a >= ham);
}

/// Sonuçtaki grafik türüne göre çizim; grafik yoksa null.
Widget? grafikCiz(Map<String, dynamic> sonuc, {GrafikStili stil = const GrafikStili(), TransformationController? yakinlastirma}) =>
    switch (sonuc['grafik']) {
      'histogram' => HistogramGrafigi(sonuc, stil: stil, yakinlastirma: yakinlastirma),
      'kutu' => KutuGrafigi(sonuc, stil: stil, yakinlastirma: yakinlastirma),
      'sacilim' => SacilimGrafigi(sonuc, stil: stil, yakinlastirma: yakinlastirma),
      _ => null,
    };

/// Ekran okuyucuya grafiğin metin özetini verir; fl_chart çizimleri kendi başına okunmaz.
Widget grafikEtiketi(String aciklama, Widget grafik) =>
    Semantics(container: true, image: true, label: aciklama, child: ExcludeSemantics(child: grafik));

/// Başlık, eksen adları ve gösterge; grafiğin kendisi [child], ekran okuyucu özeti [aciklama].
class GrafikCercevesi extends StatelessWidget {
  final GrafikStili stil;
  final List<(Color, String)> gosterge;
  final String aciklama;
  final Widget child;
  const GrafikCercevesi({super.key, required this.stil, required this.gosterge, required this.aciklama, required this.child});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final eksenYazisi = tt.labelMedium?.copyWith(color: cs.onSurfaceVariant);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (stil.baslik.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: Bosluk.s),
          child: Text(stil.baslik, textAlign: TextAlign.center, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ),
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (stil.yAdi.isNotEmpty) RotatedBox(quarterTurns: 3, child: Center(child: Text(stil.yAdi, style: eksenYazisi))),
          Expanded(child: grafikEtiketi(aciklama, child)),
        ]),
      ),
      if (stil.xAdi.isNotEmpty) Padding(padding: const EdgeInsets.only(top: Bosluk.xs), child: Text(stil.xAdi, textAlign: TextAlign.center, style: eksenYazisi)),
      if (stil.gosterge && gosterge.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: Bosluk.s),
          child: Wrap(alignment: WrapAlignment.center, spacing: Bosluk.l, runSpacing: Bosluk.xs, children: [
            for (final (renk, ad) in gosterge)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 12, height: 12, decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: Bosluk.xs),
                Text(ad, style: tt.labelMedium),
              ]),
          ]),
        ),
    ]);
  }
}

FlGridData _izgara(GrafikStili s, {bool dikey = true, double? x, double? y}) =>
    FlGridData(show: s.izgara, drawVerticalLine: dikey, verticalInterval: x, horizontalInterval: y);

class HistogramGrafigi extends StatelessWidget {
  final Map<String, dynamic> s;
  final GrafikStili stil;
  final TransformationController? yakinlastirma;
  const HistogramGrafigi(this.s, {super.key, this.stil = const GrafikStili(), this.yakinlastirma});

  @override
  Widget build(BuildContext context) {
    final sayilar = (s['sayilar'] as List).cast<num>();
    final sinir = (s['sinirlar'] as List).map((e) => (e as num).toDouble()).toList();
    final renk = stil.renk ?? Theme.of(context).colorScheme.primary;
    final b = SonucEkrani.bicim;
    var tepe = 0;
    for (var i = 1; i < sayilar.length; i++) {
      if (sayilar[i] > sayilar[tepe]) tepe = i;
    }
    return GrafikCercevesi(
      stil: stil,
      gosterge: [(renk, 'Frekans')],
      aciklama: 'Histogram: ${sayilar.fold<num>(0, (a, e) => a + e)} gözlem, ${sayilar.length} sınıf, '
          '${b(sinir.first)} ile ${b(sinir.last)} arası. En kalabalık sınıf ${b(sinir[tepe])}–${b(sinir[tepe + 1])}: ${sayilar[tepe]} gözlem.',
      child: BarChart(
        transformationConfig: FlTransformationConfig(
          // Çubuk grafikte fl_chart yalnız yatay yakınlaştırmaya izin verir.
          scaleAxis: yakinlastirma == null ? FlScaleAxis.none : FlScaleAxis.horizontal,
          maxScale: 10,
          transformationController: yakinlastirma,
        ),
        BarChartData(
          barGroups: [
            for (var i = 0; i < sayilar.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(toY: sayilar[i].toDouble(), color: renk, width: 200 / sayilar.length, borderRadius: BorderRadius.zero),
              ]),
          ],
          gridData: _izgara(stil, dikey: false),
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
        ),
      ),
    );
  }
}

class SacilimGrafigi extends StatelessWidget {
  final Map<String, dynamic> s;
  final GrafikStili stil;
  final TransformationController? yakinlastirma;
  const SacilimGrafigi(this.s, {super.key, this.stil = const GrafikStili(), this.yakinlastirma});

  @override
  Widget build(BuildContext context) {
    final noktalar = (s['noktalar'] as List)
        .map((p) => FlSpot(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList()
      ..sort((a, b) => a.x.compareTo(b.x));
    final xs = noktalar.map((p) => p.x);
    final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
    final ys = noktalar.map((p) => p.y);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    // Uçtaki noktalar kenarda yarım kırpılmasın diye %5 pay.
    double pay(double lo, double hi) => hi > lo ? (hi - lo) * .05 : 1;
    // fl_chart'ın kendi adımı geniş ekranda (tablet) etiketleri üst üste bindiriyordu.
    final xAdim = maxX > minX ? guzelAdim(maxX - minX) : 1.0, yAdim = maxY > minY ? guzelAdim(maxY - minY) : 1.0;
    final egim = (s['egim'] as num).toDouble(), kes = (s['kesisim'] as num).toDouble();
    final cs = Theme.of(context).colorScheme;
    final renk = stil.renk ?? cs.primary;
    return GrafikCercevesi(
      stil: stil,
      gosterge: [(renk, 'Gözlemler'), if (stil.regresyonGoster) (cs.tertiary, 'Regresyon doğrusu')],
      aciklama: 'Saçılım grafiği: ${noktalar.length} gözlem; x ${SonucEkrani.bicim(minX)} ile ${SonucEkrani.bicim(maxX)}, '
          'y ${SonucEkrani.bicim(minY)} ile ${SonucEkrani.bicim(maxY)} arası.'
          '${stil.regresyonGoster ? ' Regresyon doğrusu: y = ${SonucEkrani.bicim(kes)} + ${SonucEkrani.bicim(egim)} · x.' : ''}',
      child: LineChart(
        transformationConfig: FlTransformationConfig(
          scaleAxis: yakinlastirma == null ? FlScaleAxis.none : FlScaleAxis.free,
          maxScale: 20,
          transformationController: yakinlastirma,
        ),
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              show: stil.regresyonGoster,
              spots: [FlSpot(minX, egim * minX + kes), FlSpot(maxX, egim * maxX + kes)],
              color: cs.tertiary,
              barWidth: stil.cizgi,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              spots: noktalar,
              barWidth: 0,
              color: Colors.transparent,
              dotData: FlDotData(
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: stil.nokta, color: renk, strokeWidth: 0),
              ),
            ),
          ],
          minX: minX - pay(minX, maxX),
          maxX: maxX + pay(minX, maxX),
          minY: minY - pay(minY, maxY),
          maxY: maxY + pay(minY, maxY),
          clipData: const FlClipData.all(),
          gridData: _izgara(stil, x: xAdim, y: yAdim),
          borderData: FlBorderData(show: false),
          // Uçtaki ara değer etiketleri ("53.2") yuvarlak etiketlerin üstüne biniyordu.
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 40, interval: yAdim, minIncluded: false, maxIncluded: false)),
            bottomTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: true, reservedSize: 28, interval: xAdim, minIncluded: false, maxIncluded: false)),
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
                      ? LineTooltipItem('(${SonucEkrani.bicim(n.x)}, ${SonucEkrani.bicim(n.y)})', TextStyle(color: cs.onInverseSurface))
                      : null,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kutu grafiği; kutuya dokununca o sütunun beş sayı özeti altta yazılır.
class KutuGrafigi extends StatefulWidget {
  final Map<String, dynamic> s;
  final GrafikStili stil;
  final TransformationController? yakinlastirma;
  const KutuGrafigi(this.s, {super.key, this.stil = const GrafikStili(), this.yakinlastirma});

  @override
  State<KutuGrafigi> createState() => _KutuGrafigiState();
}

class _KutuGrafigiState extends State<KutuGrafigi> {
  int? _secili;

  @override
  Widget build(BuildContext context) {
    final kutular = (widget.s['kutular'] as List).cast<Map<String, dynamic>>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final secili = _secili != null && _secili! < kutular.length ? kutular[_secili!] : null;
    final b = SonucEkrani.bicim;
    Widget cizim = LayoutBuilder(
      builder: (context, c) => GestureDetector(
        onTapUp: (d) => setState(() {
          final genislik = (c.maxWidth - _KutuBoyaci.solPay) / kutular.length;
          final i = ((d.localPosition.dx - _KutuBoyaci.solPay) / genislik).floor();
          _secili = i >= 0 && i < kutular.length && i != _secili ? i : null;
        }),
        child: CustomPaint(
          painter: _KutuBoyaci(kutular, cs, tt.bodySmall!, widget.stil, _secili),
          size: Size.infinite,
        ),
      ),
    );
    if (widget.yakinlastirma != null) {
      cizim = InteractiveViewer(transformationController: widget.yakinlastirma, maxScale: 6, child: cizim);
    }
    return GrafikCercevesi(
      stil: widget.stil,
      gosterge: [(widget.stil.renk?.withValues(alpha: .35) ?? cs.primaryContainer, 'Çeyrekler arası (Q1–Q3)'), (cs.error, 'Aykırı değer')],
      aciklama: 'Kutu grafiği. ${[
        for (final k in kutular)
          '${k['sutun']}: alt bıyık ${b(k['alt_biyik'])}, Q1 ${b(k['q1'])}, medyan ${b(k['medyan'])}, '
              'Q3 ${b(k['q3'])}, üst bıyık ${b(k['ust_biyik'])}, ${(k['aykirilar'] as List).length} aykırı değer'
      ].join('. ')}.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: ClipRect(child: cizim)),
        if (secili != null)
          Padding(
            padding: const EdgeInsets.only(top: Bosluk.s),
            child: Text(
              '${secili['sutun']}: alt bıyık ${b(secili['alt_biyik'])} · Q1 ${b(secili['q1'])} · medyan ${b(secili['medyan'])} · '
              'Q3 ${b(secili['q3'])} · üst bıyık ${b(secili['ust_biyik'])} · ${(secili['aykirilar'] as List).length} aykırı',
              textAlign: TextAlign.center,
              style: tt.bodySmall,
            ),
          ),
      ]),
    );
  }
}

class _KutuBoyaci extends CustomPainter {
  /// Sol eksen etiketlerine ayrılan genişlik.
  static const solPay = 40.0;

  final List<Map<String, dynamic>> kutular;
  final ColorScheme cs;
  final TextStyle yazi;
  final GrafikStili stil;
  final int? secili;
  _KutuBoyaci(this.kutular, this.cs, this.yazi, this.stil, this.secili);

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
    const alt = 24.0, ust = 8.0;
    double y(double v) => ust + (size.height - alt - ust) * (1 - (v - lo) / (hi - lo));

    // Sol eksen: yuvarlak adımlı etiketler ve isteğe bağlı ızgara.
    final adim = guzelAdim(hi - lo);
    final izgara = Paint()
      ..color = cs.outlineVariant
      ..strokeWidth = .5;
    for (var v = (lo / adim).ceil() * adim; v <= hi + 1e-9 * adim; v += adim) {
      final tp = TextPainter(text: TextSpan(text: SonucEkrani.bicim(v), style: yazi), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(solPay - 6 - tp.width, y(v) - tp.height / 2));
      if (stil.izgara) canvas.drawLine(Offset(solPay, y(v)), Offset(size.width, y(v)), izgara);
    }

    final cizgi = Paint()
      ..color = cs.onSurface
      ..strokeWidth = stil.cizgi
      ..style = PaintingStyle.stroke;
    final genislik = (size.width - solPay) / kutular.length;

    for (var i = 0; i < kutular.length; i++) {
      final k = kutular[i];
      final cx = solPay + genislik * (i + .5), w = math.min(60.0, genislik * .5);
      final kutu = Rect.fromLTRB(cx - w / 2, y(_d(k['q3'])), cx + w / 2, y(_d(k['q1'])));
      final dolgu = Paint()..color = stil.renk?.withValues(alpha: i == secili ? .6 : .35) ?? (i == secili ? cs.primary.withValues(alpha: .4) : cs.primaryContainer);
      canvas.drawLine(Offset(cx, y(_d(k['ust_biyik']))), Offset(cx, kutu.top), cizgi);
      canvas.drawLine(Offset(cx, kutu.bottom), Offset(cx, y(_d(k['alt_biyik']))), cizgi);
      for (final b in [k['ust_biyik'], k['alt_biyik']]) {
        canvas.drawLine(Offset(cx - w / 4, y(_d(b))), Offset(cx + w / 4, y(_d(b))), cizgi);
      }
      canvas.drawRect(kutu, dolgu);
      canvas.drawRect(kutu, cizgi);
      canvas.drawLine(Offset(kutu.left, y(_d(k['medyan']))), Offset(kutu.right, y(_d(k['medyan']))),
          Paint()
            ..color = cs.onSurface
            ..strokeWidth = stil.cizgi + 1);
      for (final a in (k['aykirilar'] as List)) {
        canvas.drawCircle(Offset(cx, y(_d(a))), stil.nokta - 1, Paint()..color = cs.error);
      }
      final tp = TextPainter(text: TextSpan(text: k['sutun'] as String, style: yazi), textDirection: TextDirection.ltr)
        ..layout(maxWidth: genislik);
      tp.paint(canvas, Offset(cx - tp.width / 2, size.height - alt + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _KutuBoyaci old) =>
      old.kutular != kutular || old.stil != stil || old.secili != secili || old.cs != cs;
}
