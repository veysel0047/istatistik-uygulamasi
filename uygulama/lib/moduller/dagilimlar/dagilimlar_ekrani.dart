import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../cekirdek/ayarlar/ayarlar.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/hesap/olasilik.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../sonuc_ekrani.dart';

const dagilimRengi = Color(0xFF0891B2);

enum Hesap {
  solKuyruk('P(X ≤ x)'),
  sagKuyruk('P(X ≥ x)'),
  arasi('P(a ≤ X ≤ b)'),
  ters('Kritik değer');

  final String ad;
  const Hesap(this.ad);
}

enum Kuyruk { sol, sag, iki }

/// Olasılık Dağılımları modülü: dağılımı ve parametreleri seç, olasılığı ya da kritik değeri gör.
class DagilimlarEkrani extends StatefulWidget {
  const DagilimlarEkrani({super.key});

  @override
  State<DagilimlarEkrani> createState() => _DagilimlarEkraniState();
}

class _DagilimlarEkraniState extends State<DagilimlarEkrani> {
  var _tanim = dagilimKatalogu.first;
  var _hesap = Hesap.solKuyruk;
  var _kuyruk = Kuyruk.iki;

  /// Her dağılımın parametreleri ayrı tutulur; dağılım değiştirip dönünce kaybolmasın.
  final _parametreler = {
    for (final t in dagilimKatalogu)
      t.ad: [for (final p in t.parametreler) TextEditingController(text: _yaz(p.varsayilan))],
  };
  final _x = TextEditingController(text: '1.96');
  final _a = TextEditingController(text: '-1');
  final _b = TextEditingController(text: '1');
  final _p = TextEditingController(text: '0.05');

  static String _yaz(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  static double? _oku(TextEditingController k) => double.tryParse(k.text.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    for (final k in [..._parametreler.values.expand((l) => l), _x, _a, _b, _p]) {
      k.dispose();
    }
    super.dispose();
  }

  /// Girdilerden dağılımı ve sonucu hesaplar; hata varsa mesajı döner.
  ({Dagilim? d, String? hata, String? sonuc, String? aciklama, List<(double, double)> bolgeler}) _hesapla() {
    final Dagilim d;
    try {
      final prm = [for (final k in _parametreler[_tanim.ad]!) _oku(k) ?? double.nan];
      if (prm.any((v) => v.isNaN)) return (d: null, hata: 'Parametreleri sayı olarak gir', sonuc: null, aciklama: null, bolgeler: []);
      d = dagilimOlustur(_tanim.ad, prm);
    } on FormatException catch (e) {
      return (d: null, hata: e.message, sonuc: null, aciklama: null, bolgeler: []);
    }
    String sayi(double v) => v.isNaN ? 'tanımsız' : (v.isInfinite ? (v > 0 ? '∞' : '−∞') : SonucEkrani.bicim(v));
    ({Dagilim? d, String? hata, String? sonuc, String? aciklama, List<(double, double)> bolgeler}) hata(String m) =>
        (d: d, hata: m, sonuc: null, aciklama: null, bolgeler: []);
    const sonsuz = double.infinity;

    switch (_hesap) {
      case Hesap.solKuyruk || Hesap.sagKuyruk:
        final x = _oku(_x);
        if (x == null) return hata('x değerini gir');
        final sol = _hesap == Hesap.solKuyruk;
        final p = sol ? d.bdf(x) : d.enAz(x);
        final xg = d.kesikli ? sayi(x.floorToDouble()) : sayi(x);
        return (
          d: d,
          hata: null,
          sonuc: sayi(p),
          aciklama: sol ? 'P(X ≤ $xg)' : 'P(X ≥ ${d.kesikli ? sayi(x.ceilToDouble()) : xg})',
          bolgeler: [sol ? (-sonsuz, x) : (x, sonsuz)],
        );
      case Hesap.arasi:
        final a = _oku(_a), b = _oku(_b);
        if (a == null || b == null) return hata('a ve b değerlerini gir');
        if (a > b) return hata('a, b\'den büyük olamaz');
        return (d: d, hata: null, sonuc: sayi(d.arasi(a, b)), aciklama: 'P(${sayi(a)} ≤ X ≤ ${sayi(b)})', bolgeler: [(a, b)]);
      case Hesap.ters:
        final p = _oku(_p);
        if (p == null || p <= 0 || p >= 1) return hata('Olasılık 0 ile 1 arasında olmalı');
        if (d.kesikli) {
          final k = d.ters(p);
          return (
            d: d,
            hata: null,
            sonuc: sayi(k),
            aciklama: 'P(X ≤ x) ≥ ${sayi(p)} olan en küçük x · P(X ≤ ${sayi(k)}) = ${sayi(d.bdf(k))}',
            bolgeler: [(-sonsuz, k)],
          );
        }
        return switch (_kuyruk) {
          Kuyruk.sol => (d: d, hata: null, sonuc: sayi(d.ters(p)), aciklama: 'P(X ≤ x) = ${sayi(p)}', bolgeler: [(-sonsuz, d.ters(p))]),
          Kuyruk.sag => (d: d, hata: null, sonuc: sayi(d.ters(1 - p)), aciklama: 'P(X ≥ x) = ${sayi(p)}', bolgeler: [(d.ters(1 - p), sonsuz)]),
          Kuyruk.iki => (
              d: d,
              hata: null,
              sonuc: '${sayi(d.ters(p / 2))}  ve  ${sayi(d.ters(1 - p / 2))}',
              aciklama: 'Her kuyrukta ${sayi(p / 2)}; aradaki alan ${sayi(1 - p)}',
              bolgeler: [(-sonsuz, d.ters(p / 2)), (d.ters(1 - p / 2), sonsuz)],
            ),
        };
    }
  }

  Widget _sayiAlani(TextEditingController k, String etiket) => TextField(
        controller: k,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: InputDecoration(labelText: etiket),
        onChanged: (_) => setState(() {}),
      );

  @override
  Widget build(BuildContext context) {
    final r = _hesapla();
    final d = r.d;
    final tt = Theme.of(context).textTheme;
    final ton = modulTonlari(context, dagilimRengi);
    final parametreler = _parametreler[_tanim.ad]!;

    return Scaffold(
      appBar: AppBar(title: const Text('Olasılık Dağılımları')),
      body: ListenableBuilder(
        listenable: Ayarlar.ornek,
        builder: (context, _) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.l, Bosluk.l, Bosluk.xxl), children: [
              const BolumBasligi('DAĞILIM'),
              Wrap(spacing: Bosluk.s, runSpacing: Bosluk.s, children: [
                for (final t in dagilimKatalogu)
                  ChoiceChip(
                    label: Text(t.baslik),
                    selected: t == _tanim,
                    onSelected: (_) => setState(() => _tanim = t),
                  ),
              ]),
              const SizedBox(height: Bosluk.l),
              Row(children: [
                for (final (i, p) in _tanim.parametreler.indexed) ...[
                  if (i > 0) const SizedBox(width: Bosluk.m),
                  Expanded(child: _sayiAlani(parametreler[i], p.baslik)),
                ],
              ]),
              const SizedBox(height: Bosluk.xl),
              const BolumBasligi('HESAP'),
              DropdownButtonFormField<Hesap>(
                initialValue: _hesap,
                decoration: const InputDecoration(labelText: 'Ne hesaplansın?'),
                items: [for (final h in Hesap.values) DropdownMenuItem(value: h, child: Text(h.ad))],
                onChanged: (h) => setState(() => _hesap = h!),
              ),
              const SizedBox(height: Bosluk.m),
              switch (_hesap) {
                Hesap.solKuyruk || Hesap.sagKuyruk => _sayiAlani(_x, 'x'),
                Hesap.arasi => Row(children: [
                    Expanded(child: _sayiAlani(_a, 'a')),
                    const SizedBox(width: Bosluk.m),
                    Expanded(child: _sayiAlani(_b, 'b')),
                  ]),
                Hesap.ters => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _sayiAlani(_p, d?.kesikli == true ? 'Birikimli olasılık (p)' : 'Kuyruk olasılığı (α)'),
                    if (d?.kesikli != true) ...[
                      const SizedBox(height: Bosluk.m),
                      SegmentedButton<Kuyruk>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: Kuyruk.sol, label: Text('Sol kuyruk')),
                          ButtonSegment(value: Kuyruk.sag, label: Text('Sağ kuyruk')),
                          ButtonSegment(value: Kuyruk.iki, label: Text('İki yönlü')),
                        ],
                        selected: {_kuyruk},
                        onSelectionChanged: (s) => setState(() => _kuyruk = s.first),
                      ),
                    ],
                  ]),
              },
              const SizedBox(height: Bosluk.l),
              Card(
                color: ton.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(Bosluk.l),
                  child: r.hata != null
                      ? Row(children: [
                          Icon(Icons.error_outline, color: ton.onPrimaryContainer),
                          const SizedBox(width: Bosluk.m),
                          Expanded(child: Text(r.hata!, style: TextStyle(color: ton.onPrimaryContainer))),
                        ])
                      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.aciklama!, style: tt.bodyMedium?.copyWith(color: ton.onPrimaryContainer)),
                          const SizedBox(height: Bosluk.xs),
                          SelectableText(r.sonuc!,
                              style: tt.headlineMedium?.copyWith(
                                  color: ton.onPrimaryContainer, fontFeatures: const [FontFeature.tabularFigures()])),
                        ]),
                ),
              ),
              if (d != null) ...[
                const SizedBox(height: Bosluk.s),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Bosluk.s, Bosluk.l, Bosluk.l, Bosluk.s),
                    child: Semantics(
                      label: '${_tanim.baslik} dağılımının grafiği; taralı alan hesaplanan olasılığı gösterir',
                      child: SizedBox(height: 240, child: _Grafik(d: d, bolgeler: r.bolgeler, renk: ton.primary)),
                    ),
                  ),
                ),
                const SizedBox(height: Bosluk.s),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Bosluk.l),
                    child: Wrap(spacing: Bosluk.xl, runSpacing: Bosluk.s, children: [
                      for (final (ad, v) in [
                        ('Ortalama', d.ortalama),
                        ('Varyans', d.varyans),
                        ('Std. sapma', math.sqrt(d.varyans)),
                      ])
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(ad, style: tt.labelMedium),
                          Text(v.isNaN ? 'tanımsız' : (v.isInfinite ? '∞' : SonucEkrani.bicim(v)), style: tt.titleMedium),
                        ]),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Aralığı yaklaşık 6 parçaya bölen 1, 2, 2,5 ya da 5 × 10ⁿ adım.
double _guzelAdim(double aralik) {
  final ham = aralik / 6, us = math.pow(10, (math.log(ham) / math.ln10).floor()).toDouble();
  return [1, 2, 2.5, 5, 10].map((m) => m * us).firstWhere((a) => a >= ham);
}

/// Yoğunluk eğrisi (kesiklide çubuklar); [bolgeler] içindeki alan taranır.
class _Grafik extends StatelessWidget {
  final Dagilim d;
  final List<(double, double)> bolgeler;
  final Color renk;
  const _Grafik({required this.d, required this.bolgeler, required this.renk});

  bool _icinde(double x) => bolgeler.any((b) => x >= b.$1 && x <= b.$2);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    var (lo, hi) = d.aralik;
    // Uçtaki etiketler (ör. 0,42) yuvarlak etiketlerin üstüne binmesin; x ekseninde 5–7 okunur etiket.
    FlTitlesData eksen(double xAdim) => FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 44, minIncluded: false, maxIncluded: false)),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                  showTitles: true, reservedSize: 28, interval: xAdim, minIncluded: false, maxIncluded: false)),
        );

    if (d.kesikli) {
      // Çok geniş aralıkta binlerce çubuk okunmaz ve yavaşlar; ortalamanın çevresi gösterilir.
      if (hi - lo > 120) {
        lo = math.max(lo, (d.ortalama - 60).floorToDouble());
        hi = lo + 120;
      }
      final ks = [for (var k = lo; k <= hi; k++) k];
      // Çubuk grafikte her çubuğun etiketi vardır; yalnız yuvarlak adımdakiler yazılır.
      final kAdim = math.max(1, _guzelAdim(ks.length.toDouble()).round());
      final cubukEksen = eksen(1);
      return BarChart(BarChartData(
        titlesData: cubukEksen.copyWith(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, m) => v.toInt() % kAdim == 0
                  ? SideTitleWidget(meta: m, child: Text('${v.toInt()}', style: Theme.of(context).textTheme.labelSmall))
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(drawVerticalLine: false),
        barTouchData: BarTouchData(enabled: false),
        barGroups: [
          for (final k in ks)
            BarChartGroupData(x: k.toInt(), barRods: [
              BarChartRodData(
                toY: d.yogunluk(k),
                width: math.max(2, 240 / ks.length),
                color: _icinde(k) ? renk : cs.outlineVariant,
                borderRadius: BorderRadius.zero,
              ),
            ]),
        ],
      ));
    }

    const adet = 240;
    final adim = (hi - lo) / adet;
    final noktalar = [
      for (var i = 0; i <= adet; i++)
        if (d.yogunluk(lo + i * adim) case final y when y.isFinite) FlSpot(lo + i * adim, y),
    ];
    // χ²(1) gibi sıfırda sonsuza giden yoğunluklarda tepe kırpılır; eğrinin geri kalanı görünür kalsın.
    final siralanmis = [for (final n in noktalar) n.y]..sort();
    final ustY = math.min(siralanmis.last, 3 * siralanmis[(siralanmis.length * 0.9).floor()]) * 1.05;

    List<FlSpot> bolge((double, double) b) {
      final a = math.max(lo, b.$1), c = math.min(hi, b.$2);
      if (!(a < c)) return [];
      return [
        for (var i = 0; i <= 60; i++)
          if (d.yogunluk(a + (c - a) * i / 60) case final y when y.isFinite) FlSpot(a + (c - a) * i / 60, math.min(y, ustY)),
      ];
    }

    return LineChart(LineChartData(
      minX: lo,
      maxX: hi,
      minY: 0,
      maxY: ustY,
      clipData: const FlClipData.all(),
      titlesData: eksen(_guzelAdim(hi - lo)),
      borderData: FlBorderData(show: false),
      gridData: const FlGridData(drawVerticalLine: false),
      lineTouchData: const LineTouchData(enabled: false),
      lineBarsData: [
        for (final b in bolgeler)
          if (bolge(b) case final s when s.length > 1)
            LineChartBarData(
              spots: s,
              barWidth: 0,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: renk.withValues(alpha: .35)),
            ),
        LineChartBarData(
          spots: noktalar,
          isCurved: false,
          barWidth: 2.5,
          color: renk,
          dotData: const FlDotData(show: false),
        ),
      ],
    ));
  }
}
