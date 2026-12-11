import 'package:material_ui/material_ui.dart';

import '../../cekirdek/hesap/dagilimlar.dart';
import '../../cekirdek/hesap/olasilik.dart';
import '../../cekirdek/tasarim/tokenlar.dart';

enum Tablo { z, t, kiKare, f }

/// Bir kritik değer tablosu: başlıklar, satır etiketleri ve hücreler.
typedef TabloVerisi = ({String aciklama, String koseBasligi, List<String> sutunlar, List<(String, List<double>)> satirlar, int basamak});

const _tSd = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 40, 50, 60, 80, 100, 120];

TabloVerisi tabloVerisi(Tablo t, {double fAlfa = 0.05}) => switch (t) {
      Tablo.z => (
          aciklama: 'Standart normal birikimli olasılık Φ(z) = P(Z ≤ z). Satır: z\'nin ilk ondalığı, sütun: ikinci ondalık.',
          koseBasligi: 'z',
          sutunlar: [for (var j = 0; j < 10; j++) '.0$j'],
          satirlar: [
            for (var i = 0; i <= 34; i++) ((i / 10).toStringAsFixed(1), [for (var j = 0; j < 10; j++) normalBdf(i / 10 + j / 100)]),
          ],
          basamak: 4,
        ),
      Tablo.t => (
          aciklama: 'P(T ≥ t) = α olan t. Çift yönlü testte α\'nın yarısının sütununa bak (ör. çift yönlü 0,05 → 0,025).',
          koseBasligi: 'sd \\ α',
          sutunlar: const ['.10', '.05', '.025', '.01', '.005', '.001'],
          satirlar: [
            for (final sd in [..._tSd, null])
              (
                sd == null ? '∞' : '$sd',
                [for (final a in [.10, .05, .025, .01, .005, .001]) sd == null ? normalTers(1 - a) : TDagilimi(sd.toDouble()).ters(1 - a)],
              ),
          ],
          basamak: 3,
        ),
      Tablo.kiKare => (
          aciklama: 'P(χ² ≥ x) = α olan x (sağ kuyruk alanı α).',
          koseBasligi: 'sd \\ α',
          sutunlar: const ['.995', '.99', '.975', '.95', '.10', '.05', '.025', '.01', '.005'],
          satirlar: [
            for (final sd in [..._tSd.where((s) => s <= 30), 40, 50, 60, 80, 100])
              ('$sd', [for (final a in [.995, .99, .975, .95, .10, .05, .025, .01, .005]) KiKareDagilimi(sd.toDouble()).ters(1 - a)]),
          ],
          basamak: 3,
        ),
      Tablo.f => (
          aciklama: 'P(F ≥ f) = ${fAlfa == 0.05 ? '0,05' : '0,01'} olan f. Sütun: pay serbestlik derecesi (sd₁), satır: payda (sd₂).',
          koseBasligi: 'sd₂ \\ sd₁',
          sutunlar: const ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '12', '15', '20'],
          satirlar: [
            for (final sd2 in [..._tSd.where((s) => s <= 30), 40, 60, 120])
              (
                '$sd2',
                [for (final sd1 in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 20]) FDagilimi(sd1.toDouble(), sd2.toDouble()).ters(1 - fAlfa)],
              ),
          ],
          basamak: 2,
        ),
    };

class TablolarEkrani extends StatefulWidget {
  const TablolarEkrani({super.key});

  @override
  State<TablolarEkrani> createState() => _TablolarEkraniState();
}

class _TablolarEkraniState extends State<TablolarEkrani> {
  var _tablo = Tablo.t;
  var _fAlfa = 0.05;

  @override
  Widget build(BuildContext context) {
    final v = tabloVerisi(_tablo, fAlfa: _fAlfa);
    final tt = Theme.of(context).textTheme;
    final sayiStili = tt.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Scaffold(
      appBar: AppBar(title: const Text('Kritik değer tabloları')),
      body: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
        SegmentedButton<Tablo>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: Tablo.z, label: Text('z')),
            ButtonSegment(value: Tablo.t, label: Text('t')),
            ButtonSegment(value: Tablo.kiKare, label: Text('χ²')),
            ButtonSegment(value: Tablo.f, label: Text('F')),
          ],
          selected: {_tablo},
          onSelectionChanged: (s) => setState(() => _tablo = s.first),
        ),
        if (_tablo == Tablo.f) ...[
          const SizedBox(height: Bosluk.s),
          SegmentedButton<double>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: 0.05, label: Text('α = 0,05')), ButtonSegment(value: 0.01, label: Text('α = 0,01'))],
            selected: {_fAlfa},
            onSelectionChanged: (s) => setState(() => _fAlfa = s.first),
          ),
        ],
        const SizedBox(height: Bosluk.m),
        Text(v.aciklama, style: tt.bodySmall),
        const SizedBox(height: Bosluk.s),
        Card(
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 28,
              dataRowMaxHeight: 32,
              columnSpacing: Bosluk.l,
              horizontalMargin: Bosluk.m,
              columns: [
                DataColumn(label: Text(v.koseBasligi, style: tt.labelMedium)),
                for (final s in v.sutunlar) DataColumn(numeric: true, label: Text(s, style: tt.labelMedium)),
              ],
              rows: [
                for (final (etiket, hucreler) in v.satirlar)
                  DataRow(cells: [
                    DataCell(Text(etiket, style: tt.labelMedium)),
                    for (final h in hucreler) DataCell(Text(h.toStringAsFixed(v.basamak), style: sayiStili)),
                  ]),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
