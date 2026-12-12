import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/grafik/grafik_cizimleri.dart' show grafikEtiketi, guzelAdim;
import '../../cekirdek/hesap/analizler.dart' show hesapla;
import '../../cekirdek/hesap/simulasyon.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../sonuc_ekrani.dart';

const simulasyonRengi = Color(0xFFEA580C);

String _b(double v) => SonucEkrani.bicim(v);

final List<({String baslik, String aciklama, IconData ikon, Widget Function() ekran})> deneyler = [
  (baslik: 'Merkezî limit teoremi', aciklama: 'Kitle ne kadar çarpık olursa olsun, örnek ortalamaları normale yaklaşır', ikon: Icons.stacked_line_chart, ekran: () => const _Mlt()),
  (baslik: 'Örnekleme dağılımı', aciklama: 'Ortalama, medyan ve varyansın örnekten örneğe nasıl değiştiği', ikon: Icons.bar_chart, ekran: () => const _Orneklem()),
  (baslik: 'Büyük sayılar yasası', aciklama: 'Gözlem arttıkça ortalama gerçek değere yerleşir', ikon: Icons.timeline, ekran: () => const _Bsy()),
  (baslik: 'Güven aralığı kapsamı', aciklama: '%95 güven aralıklarının kaçı gerçek ortalamayı yakalıyor?', ikon: Icons.align_horizontal_center, ekran: () => const _Kapsam()),
];

/// Simülasyon Laboratuvarı'nın giriş ekranı.
class SimulasyonLab extends StatelessWidget {
  const SimulasyonLab({super.key});

  @override
  Widget build(BuildContext context) {
    final ton = modulTonlari(context, simulasyonRengi);
    return Scaffold(
      appBar: AppBar(title: const Text('Simülasyon Laboratuvarı')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
            const Text('Parametreleri bilinen bir kitleden binlerce kez örnek çekerek istatistiğin temel fikirlerini '
                'kendi gözünle gör. Hesaplar bu cihazda yapılır.'),
            const SizedBox(height: Bosluk.l),
            const BolumBasligi('DENEYLER'),
            for (final d in deneyler)
              Card(
                child: ListTile(
                  leading: Icon(d.ikon, color: ton.primary),
                  title: Text(d.baslik),
                  subtitle: Text(d.aciklama),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => d.ekran())),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ---------- ortak parçalar ----------

/// Deney sayfası: açıklama, denetimler, grafikler, sonuç satırları ve "yeniden örnekle".
class _Iskelet extends StatelessWidget {
  final String baslik, aciklama;
  final List<Widget> denetimler, grafikler;
  final List<(String, String)> sonuclar;
  final String? not;
  final VoidCallback yeniden;
  const _Iskelet({
    required this.baslik,
    required this.aciklama,
    required this.denetimler,
    required this.grafikler,
    required this.sonuclar,
    required this.yeniden,
    this.not,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final ton = modulTonlari(context, simulasyonRengi);
    return Scaffold(
      appBar: AppBar(title: Text(baslik)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: yeniden,
        icon: const Icon(Icons.casino_outlined),
        label: const Text('Yeniden örnekle'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.l, Bosluk.l, 96), children: [
            Text(aciklama),
            const SizedBox(height: Bosluk.l),
            for (final d in denetimler) Padding(padding: const EdgeInsets.only(bottom: Bosluk.s), child: d),
            for (final g in grafikler) Padding(padding: const EdgeInsets.only(bottom: Bosluk.m), child: g),
            Card(
              color: ton.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(Bosluk.l),
                child: Column(children: [
                  for (final (etiket, deger) in sonuclar)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Bosluk.xs),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Flexible(child: Text(etiket, style: TextStyle(color: ton.onPrimaryContainer))),
                        const SizedBox(width: Bosluk.s),
                        // Uzun değer ("3.54  (σ/√n = 3.54)") dar ekranda alt satıra geçsin, taşmasın.
                        Flexible(
                          child: Text(deger,
                              textAlign: TextAlign.end,
                              style: tt.titleMedium?.copyWith(
                                  color: ton.onPrimaryContainer, fontFeatures: const [FontFeature.tabularFigures()])),
                        ),
                      ]),
                    ),
                ]),
              ),
            ),
            if (not != null) ...[
              const SizedBox(height: Bosluk.s),
              Text(not!, style: tt.bodySmall),
            ],
          ]),
        ),
      ),
    );
  }
}

Widget _kitleSec(Kitle k, ValueChanged<Kitle> degisti) => DropdownButtonFormField<Kitle>(
      isExpanded: true,
      initialValue: k,
      decoration: const InputDecoration(labelText: 'Kitle'),
      items: [for (final k in Kitle.values) DropdownMenuItem(value: k, child: Text(k.ad))],
      onChanged: (v) => degisti(v!),
    );

class _Kaydirici extends StatelessWidget {
  final String etiket;
  final int deger, min, max;
  final ValueChanged<int> degisti;
  const _Kaydirici({required this.etiket, required this.deger, required this.min, required this.max, required this.degisti});

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(width: 72, child: Text(etiket)),
        Expanded(
          child: Slider(
            value: deger.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            label: '$deger',
            onChanged: (v) => degisti(v.round()),
          ),
        ),
        SizedBox(width: 40, child: Text('$deger', textAlign: TextAlign.end)),
      ]);
}

Widget _segment<T>(String etiket, Map<T, String> secenekler, T secili, ValueChanged<T> degisti) => Row(children: [
      SizedBox(width: 72, child: Text(etiket)),
      Expanded(
        child: SegmentedButton<T>(
          showSelectedIcon: false,
          segments: [for (final MapEntry(:key, :value) in secenekler.entries) ButtonSegment(value: key, label: Text(value))],
          selected: {secili},
          onSelectionChanged: (s) => degisti(s.first),
        ),
      ),
    ]);

/// Başlıklı grafik kartı.
class _GrafikKarti extends StatelessWidget {
  final String baslik;
  final Widget child;
  final double yukseklik;
  const _GrafikKarti(this.baslik, this.child, {this.yukseklik = 200});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Bosluk.s, Bosluk.m, Bosluk.l, Bosluk.s),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(left: Bosluk.s), child: Text(baslik, style: Theme.of(context).textTheme.titleSmall)),
            const SizedBox(height: Bosluk.s),
            // Ayrıntı ekrandaki açıklama metninde; ekran okuyucu grafiğin adını duyar.
            SizedBox(height: yukseklik, child: grafikEtiketi('$baslik grafiği', child)),
          ]),
        ),
      );
}

const _eksenler = FlTitlesData(
  topTitles: AxisTitles(),
  rightTitles: AxisTitles(),
  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 44, minIncluded: false, maxIncluded: false)),
  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, minIncluded: false, maxIncluded: false)),
);

/// Değerlerin yoğunluk ölçekli histogramı; istenirse üstüne bir eğri ve gerçek değer çizgisi.
Widget _histogram(BuildContext context, List<double> degerler, {double Function(double)? egri, double? gercek}) {
  final cs = Theme.of(context).colorScheme;
  final h = hesapla('histogram', {'d': degerler}, {'sutun': 'd', 'kutu_sayisi': 30});
  final sinir = [for (final v in h['sinirlar'] as List) (v as num).toDouble()];
  final sayi = [for (final v in h['sayilar'] as List) (v as num).toDouble()];
  final w = sinir[1] - sinir[0];
  // Basamak çizgisi: her kutunun sol ve sağ ucunda aynı yükseklik (yoğunluk = sayı / (N · genişlik)).
  final basamak = [
    for (var i = 0; i < sayi.length; i++) ...[
      FlSpot(sinir[i], sayi[i] / (degerler.length * w)),
      FlSpot(sinir[i + 1], sayi[i] / (degerler.length * w)),
    ],
  ];
  final lo = sinir.first, hi = sinir.last;
  return LineChart(LineChartData(
    minX: lo,
    maxX: hi,
    minY: 0,
    lineBarsData: [
      LineChartBarData(
        spots: basamak,
        color: cs.primary,
        barWidth: 1,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: cs.primary.withValues(alpha: .3)),
      ),
      if (egri != null)
        LineChartBarData(
          spots: [for (var i = 0; i <= 120; i++) FlSpot(lo + (hi - lo) * i / 120, egri(lo + (hi - lo) * i / 120))],
          isCurved: true,
          color: simulasyonRengi,
          barWidth: 2.5,
          dotData: const FlDotData(show: false),
        ),
    ],
    extraLinesData: gercek == null
        ? null
        : ExtraLinesData(verticalLines: [VerticalLine(x: gercek, color: cs.onSurface, strokeWidth: 1.5, dashArray: [6, 4])]),
    lineTouchData: const LineTouchData(enabled: false),
    gridData: const FlGridData(drawVerticalLine: false),
    borderData: FlBorderData(show: false),
    titlesData: _eksenler,
  ));
}

/// Kitlenin şekli (yoğunluk eğrisi; Bernoulli'de iki çubuk).
Widget _kitleGrafigi(BuildContext context, Kitle k) {
  final cs = Theme.of(context).colorScheme;
  final (lo, hi) = k.aralik;
  final spots = k.kesikli
      ? [
          for (final x in [0.0, 1.0]) ...[FlSpot(x - .15, 0), FlSpot(x - .15, k.yogunluk(x)), FlSpot(x + .15, k.yogunluk(x)), FlSpot(x + .15, 0)],
        ]
      : [for (var i = 0; i <= 200; i++) FlSpot(lo + (hi - lo) * i / 200, k.yogunluk(lo + (hi - lo) * i / 200))];
  return LineChart(LineChartData(
    minX: lo,
    maxX: hi,
    minY: 0,
    lineBarsData: [
      LineChartBarData(
        spots: spots,
        color: cs.secondary,
        barWidth: 2,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: cs.secondary.withValues(alpha: .2)),
      ),
    ],
    extraLinesData: ExtraLinesData(verticalLines: [VerticalLine(x: k.ortalama, color: cs.onSurface, strokeWidth: 1.5, dashArray: [6, 4])]),
    lineTouchData: const LineTouchData(enabled: false),
    gridData: const FlGridData(drawVerticalLine: false),
    borderData: FlBorderData(show: false),
    titlesData: _eksenler,
  ));
}

/// Deneylerin ortak durumu: kitle ve tohum.
abstract class _DeneyState<T extends StatefulWidget> extends State<T> {
  var kitle = Kitle.ustel;
  var tohum = 1;
  math.Random get rastgele => math.Random(tohum);
  void yeniden() => setState(() => tohum++);
}

// ---------- merkezî limit teoremi ----------

class _Mlt extends StatefulWidget {
  const _Mlt();
  @override
  State<_Mlt> createState() => _MltState();
}

class _MltState extends _DeneyState<_Mlt> {
  var _n = 2;
  var _tekrar = 2000;

  @override
  Widget build(BuildContext context) {
    final ortalamalar = orneklemDagilimi(kitle, _n, _tekrar, Istatistik.ortalama, rastgele);
    final o = ozet(ortalamalar);
    final se = kitle.standartSapma / math.sqrt(_n);
    return _Iskelet(
      baslik: 'Merkezî limit teoremi',
      aciklama: 'Kitleden n gözlemlik örnek çekilir ve ortalaması alınır; bu $_tekrar kez tekrarlanır. '
          'n büyüdükçe ortalamaların dağılımı, kitle çarpık ya da iki tepeli olsa bile turuncu normal eğriye '
          'N(μ, σ/√n) yaklaşır ve daralır.',
      denetimler: [
        _kitleSec(kitle, (v) => setState(() => kitle = v)),
        _Kaydirici(etiket: 'n', deger: _n, min: 1, max: 100, degisti: (v) => setState(() => _n = v)),
        _segment('Tekrar', {500: '500', 2000: '2000', 5000: '5000'}, _tekrar, (v) => setState(() => _tekrar = v)),
      ],
      grafikler: [
        _GrafikKarti('Kitle', _kitleGrafigi(context, kitle), yukseklik: 140),
        _GrafikKarti('$_tekrar örnek ortalamasının dağılımı (n = $_n)',
            _histogram(context, ortalamalar, egri: (x) => normalYogunluk(x, kitle.ortalama, se), gercek: kitle.ortalama)),
      ],
      sonuclar: [
        ('Ortalamaların ortalaması', '${_b(o.ortalama)}  (μ = ${_b(kitle.ortalama)})'),
        ('Ortalamaların std. sapması', '${_b(o.ss)}  (σ/√n = ${_b(se)})'),
      ],
      not: 'Kesikli çizgi kitle ortalaması μ. Çarpık kitlede küçük n\'de dağılım hâlâ çarpıktır; '
          '"n ≥ 30 yeter" kuralı kaba bir ölçüdür, çarpıklık arttıkça daha büyük n gerekir.',
      yeniden: yeniden,
    );
  }
}

// ---------- örnekleme dağılımı ----------

class _Orneklem extends StatefulWidget {
  const _Orneklem();
  @override
  State<_Orneklem> createState() => _OrneklemState();
}

class _OrneklemState extends _DeneyState<_Orneklem> {
  var _n = 10;
  var _istatistik = Istatistik.medyan;

  @override
  Widget build(BuildContext context) {
    final n = math.max(_n, 2);
    final degerler = orneklemDagilimi(kitle, n, 2000, _istatistik, rastgele);
    final o = ozet(degerler);
    final gercek = _istatistik.gercek(kitle);
    return _Iskelet(
      baslik: 'Örnekleme dağılımı',
      aciklama: 'Her örnekte seçilen istatistik hesaplanır; 2000 örnekteki değerlerin dağılımı o istatistiğin '
          'örnekleme dağılımıdır. Bu dağılımın standart sapması istatistiğin standart hatasıdır.',
      denetimler: [
        _kitleSec(kitle, (v) => setState(() => kitle = v)),
        _segment('İstatistik', {for (final i in Istatistik.values) i: i.ad}, _istatistik, (v) => setState(() => _istatistik = v)),
        _Kaydirici(etiket: 'n', deger: n, min: 2, max: 100, degisti: (v) => setState(() => _n = v)),
      ],
      grafikler: [
        _GrafikKarti('2000 örnekte ${_istatistik.ad.toLowerCase()} (n = $n)', _histogram(context, degerler, gercek: gercek)),
      ],
      sonuclar: [
        ('Değerlerin ortalaması', _b(o.ortalama)),
        if (gercek != null) ('Kitledeki gerçek değer', _b(gercek)),
        if (gercek != null) ('Yanlılık (ortalama − gerçek)', _b(o.ortalama - gercek)),
        ('Standart hata (gözlenen)', _b(o.ss)),
        if (_istatistik == Istatistik.ortalama) ('σ/√n (teorik)', _b(kitle.standartSapma / math.sqrt(n))),
      ],
      not: 'Örneklem varyansı n − 1\'e bölündüğü için yansızdır: değerlerin ortalaması σ²\'ye yakın çıkar. '
          'Medyan, normal kitlede ortalamadan daha geniş dağılır (yaklaşık 1,25 kat); yani daha az etkindir.',
      yeniden: yeniden,
    );
  }
}

// ---------- büyük sayılar yasası ----------

class _Bsy extends StatefulWidget {
  const _Bsy();
  @override
  State<_Bsy> createState() => _BsyState();
}

class _BsyState extends _DeneyState<_Bsy> {
  var _adet = 1000;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = rastgele;
    final yollar = [for (var i = 0; i < 3; i++) yuruyenOrtalama(kitle, _adet, r)];
    final renkler = [cs.primary, simulasyonRengi, cs.tertiary];
    // Çizim için en çok ~400 nokta: büyük N'de grafik akıcı kalsın.
    final adim = math.max(1, _adet ~/ 400);
    return _Iskelet(
      baslik: 'Büyük sayılar yasası',
      aciklama: 'Aynı kitleden üç ayrı gözlem dizisi çekilir; her noktada o ana kadarki gözlemlerin ortalaması çizilir. '
          'Başta ortalamalar büyük dalgalanır; gözlem sayısı arttıkça üçü de gerçek ortalamaya (kesikli çizgi) yerleşir.',
      denetimler: [
        _kitleSec(kitle, (v) => setState(() => kitle = v)),
        _segment('Gözlem', {100: '100', 1000: '1000', 10000: '10 000'}, _adet, (v) => setState(() => _adet = v)),
      ],
      grafikler: [
        _GrafikKarti(
          'Yürüyen ortalama',
          LineChart(LineChartData(
            minX: 1,
            maxX: _adet.toDouble(),
            lineBarsData: [
              for (var y = 0; y < 3; y++)
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < _adet; i += adim) FlSpot(i + 1.0, yollar[y][i]),
                    FlSpot(_adet.toDouble(), yollar[y].last),
                  ],
                  color: renkler[y],
                  barWidth: 1.5,
                  dotData: const FlDotData(show: false),
                ),
            ],
            extraLinesData: ExtraLinesData(
                horizontalLines: [HorizontalLine(y: kitle.ortalama, color: cs.onSurface, strokeWidth: 1.5, dashArray: [6, 4])]),
            lineTouchData: const LineTouchData(enabled: false),
            gridData: const FlGridData(drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            clipData: const FlClipData.all(),
            titlesData: _eksenler.copyWith(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                    showTitles: true, reservedSize: 28, interval: guzelAdim(_adet.toDouble()), minIncluded: false, maxIncluded: false),
              ),
            ),
          )),
          yukseklik: 260,
        ),
      ],
      sonuclar: [
        ('Gerçek ortalama (μ)', _b(kitle.ortalama)),
        for (var y = 0; y < 3; y++) ('${y + 1}. dizinin son ortalaması', _b(yollar[y].last)),
      ],
      not: 'Yasa, ortalamanın uzun vadede μ\'ye yaklaştığını söyler; kısa dizilerde "dengelenme" beklemek '
          '(kumarbaz yanılgısı) yanlıştır: önceki sapmalar düzeltilmez, yalnızca yeni gözlemler içinde erir.',
      yeniden: yeniden,
    );
  }
}

// ---------- güven aralığı kapsamı ----------

class _Kapsam extends StatefulWidget {
  const _Kapsam();
  @override
  State<_Kapsam> createState() => _KapsamState();
}

class _KapsamState extends _DeneyState<_Kapsam> {
  var _n = 10;
  var _guven = .95;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = rastgele;
    final gosterilen = guvenAraliklari(kitle, _n, 100, _guven, r);
    final uzun = guvenAraliklari(kitle, _n, 5000, _guven, r);
    double oran(List<({double alt, double ust, bool kapsar})> g) => g.where((a) => a.kapsar).length / g.length;
    final lo = gosterilen.map((a) => a.alt).reduce(math.min), hi = gosterilen.map((a) => a.ust).reduce(math.max);
    final yuzde = '%${(_guven * 100).round()}';
    return _Iskelet(
      baslik: 'Güven aralığı kapsamı',
      aciklama: 'Her biri n gözlemlik 100 örnekten $yuzde güven aralığı (x̄ ± t · s/√n) hesaplanır. '
          'Kırmızı aralıklar gerçek ortalamayı (kesikli çizgi) kaçırır. "$yuzde güven", yöntemin uzun vadede '
          'aralıkların $yuzde\'ini tutturması demektir; tek bir aralığın μ\'yü $yuzde olasılıkla içermesi değil.',
      denetimler: [
        _kitleSec(kitle, (v) => setState(() => kitle = v)),
        _Kaydirici(etiket: 'n', deger: _n, min: 2, max: 100, degisti: (v) => setState(() => _n = v)),
        _segment('Güven', {.90: '%90', .95: '%95', .99: '%99'}, _guven, (v) => setState(() => _guven = v)),
      ],
      grafikler: [
        _GrafikKarti(
          '100 güven aralığı',
          LineChart(LineChartData(
            minX: lo - (hi - lo) * .02,
            maxX: hi + (hi - lo) * .02,
            minY: -1,
            maxY: 100,
            lineBarsData: [
              for (var i = 0; i < gosterilen.length; i++)
                LineChartBarData(
                  spots: [FlSpot(gosterilen[i].alt, i.toDouble()), FlSpot(gosterilen[i].ust, i.toDouble())],
                  color: gosterilen[i].kapsar ? cs.primary.withValues(alpha: .6) : cs.error,
                  barWidth: gosterilen[i].kapsar ? 1.5 : 2.5,
                  dotData: const FlDotData(show: false),
                ),
            ],
            extraLinesData: ExtraLinesData(
                verticalLines: [VerticalLine(x: kitle.ortalama, color: cs.onSurface, strokeWidth: 1.5, dashArray: [6, 4])]),
            lineTouchData: const LineTouchData(enabled: false),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: const FlTitlesData(
              topTitles: AxisTitles(),
              rightTitles: AxisTitles(),
              leftTitles: AxisTitles(),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, minIncluded: false, maxIncluded: false)),
            ),
          )),
          yukseklik: 340,
        ),
      ],
      sonuclar: [
        ('Bu 100 aralıkta kapsama', '%${(oran(gosterilen) * 100).round()}'),
        ('5000 aralıkta kapsama', '%${(oran(uzun) * 100).toStringAsFixed(1)}'),
        ('Hedef', yuzde),
      ],
      not: 't aralığı kitlenin normal olduğunu varsayar. Üstel ya da Bernoulli kitlede küçük n ile gerçek kapsama '
          'hedefin altında kalır; n büyüdükçe MLT sayesinde hedefe yaklaşır.',
      yeniden: yeniden,
    );
  }
}
