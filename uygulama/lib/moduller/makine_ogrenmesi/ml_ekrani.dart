import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show ComputeCallback;
import 'package:material_ui/material_ui.dart';

import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/durumlar.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/grafik/grafik_cizimleri.dart' show grafikEtiketi;
import '../../cekirdek/hesap/analizler.dart' show AnalizHatasi, Veri;
import '../../cekirdek/hesap/arka_plan.dart';
import '../../cekirdek/hesap/makine_ogrenmesi.dart';
import '../../cekirdek/rapor/apa.dart' show pDegeri, sayi, sifirsiz;
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../kabuk.dart';

const mlRengi = Color(0xFF7C3AED);

typedef _Yontem = ({String baslik, String aciklama, IconData ikon, Widget Function() ekran});

final List<_Yontem> _yontemler = [
  (
    baslik: 'Lojistik regresyon',
    aciklama: 'İki kategorili bir sonucu (geçti/kaldı) sayısal değişkenlerden tahmin et',
    ikon: Icons.trending_up,
    ekran: () => const LojistikEkrani(),
  ),
  (
    baslik: 'k-ortalamalar kümeleme',
    aciklama: 'Gözlemleri benzerliklerine göre k gruba ayır',
    ikon: Icons.bubble_chart_outlined,
    ekran: () => const KOrtalamalarEkrani(),
  ),
  (
    baslik: 'Karar ağacı',
    aciklama: 'Sınıfı "eğer … ise" kurallarıyla tahmin et',
    ikon: Icons.account_tree_outlined,
    ekran: () => const KararAgaciEkrani(),
  ),
  (
    baslik: 'Temel bileşenler analizi (PCA)',
    aciklama: 'Birbiriyle ilişkili değişkenleri daha az bileşende özetle',
    ikon: Icons.scatter_plot_outlined,
    ekran: () => const PcaEkrani(),
  ),
];

/// Makine Öğrenmesi modülü. Hesaplar cihazda yapılır, veri gönderilmez.
class MlEkrani extends StatelessWidget {
  const MlEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final ton = modulTonlari(context, mlRengi);
    return Scaffold(
      appBar: AppBar(title: const Text('Makine Öğrenmesi')),
      body: _Govde([
        const Text('Hesaplar bu cihazda yapılır; verin hiçbir yere gönderilmez. '
            'Doğruluk değerleri modelin kurulduğu veriye göredir, yeni veride genellikle daha düşüktür.'),
        const SizedBox(height: Bosluk.l),
        for (final y in _yontemler)
          Card(
            child: ListTile(
              leading: Icon(y.ikon, color: ton.primary),
              title: Text(y.baslik),
              subtitle: Text(y.aciklama),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => y.ekran())),
            ),
          ),
      ]),
    );
  }
}

class _Govde extends StatelessWidget {
  final List<Widget> cocuklar;
  const _Govde(this.cocuklar);

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: cocuklar),
        ),
      );
}

// ───────────────────────── Ortak form parçaları ─────────────────────────

/// Tüm dolu değerleri sayı olan sütunlar.
List<String> _sayisalSutunlar(Map<String, List<dynamic>> v) =>
    [for (final MapEntry(:key, :value) in v.entries) if (value.any((e) => e != null) && value.every((e) => e == null || e is num)) key];

/// 2–20 farklı değerli sütunlar (sınıf olabilecekler).
List<String> _kategorikSutunlar(Map<String, List<dynamic>> v, {int enCok = 20}) => [
      for (final MapEntry(:key, :value) in v.entries)
        if (value.whereType<Object>().toSet().length case final k when k >= 2 && k <= enCok) key,
    ];

/// Yöntem ekranlarının ortak iskeleti: veri yoksa yönlendirme, form, Çalıştır, hata ya da sonuç.
class _YontemIskeleti extends StatelessWidget {
  final String baslik;
  final List<Widget> form;
  final VoidCallback? calistir;
  final bool calisiyor;
  final String? hata;
  final List<Widget> sonuc;
  const _YontemIskeleti(
      {required this.baslik, required this.form, required this.calistir, this.calisiyor = false, this.hata, this.sonuc = const []});

  @override
  Widget build(BuildContext context) {
    if (VeriDeposu.ornek.veri.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(baslik)),
        body: BosDurum(
          ikon: Icons.table_chart_outlined,
          baslik: 'Önce veri ekle',
          aciklama: 'Model kurmak için Veri sekmesinden veri gir ya da dosya yükle.',
          eylem: FilledButton(
            onPressed: () {
              Navigator.popUntil(context, (r) => r.isFirst);
              Kabuk.sekme.value = Sekme.veri.index;
            },
            child: const Text('Veri ekle'),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(baslik)),
      body: _Govde([
        for (final f in form) Padding(padding: const EdgeInsets.only(bottom: Bosluk.m), child: f),
        FilledButton.icon(
          onPressed: calisiyor ? null : calistir,
          icon: calisiyor
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow),
          label: Text(calisiyor ? 'Hesaplanıyor…' : 'Modeli kur'),
        ),
        const SizedBox(height: Bosluk.l),
        if (hata != null) HataDurumu(mesaj: hata!),
        ...sonuc,
      ]),
    );
  }
}

/// Model kurma: büyük veride ayrı isolate'te; hata ve "çalışıyor" durumu.
mixin _Calistirici<W extends StatefulWidget> on State<W> {
  String? hata;
  var calisiyor = false;

  Future<void> kos<M, R>(ComputeCallback<M, R> gorev, M mesaj, void Function(R?) yaz) async {
    setState(() => calisiyor = true);
    try {
      final r = await arkaPlanda(gorev, mesaj, satir: satirSayisi(VeriDeposu.ornek.veri));
      if (mounted) {
        setState(() {
          calisiyor = false;
          hata = null;
          yaz(r);
        });
      }
    } on AnalizHatasi catch (e) {
      if (mounted) {
        setState(() {
          calisiyor = false;
          hata = e.mesaj;
          yaz(null);
        });
      }
    }
  }
}

LojistikSonuc _lojistikIsi((Veri, String, List<String>) m) => lojistikRegresyon(m.$1, m.$2, m.$3);
(KOrtalamalarSonuc, List<double>) _kOrtIsi((Veri, List<String>, int, bool) m) =>
    (kOrtalamalar(m.$1, m.$2, m.$3, standartla: m.$4), dirsek(m.$1, m.$2, standartla: m.$4));
AgacSonuc _agacIsi((Veri, String, List<String>, int, int) m) => kararAgaci(m.$1, m.$2, m.$3, enDerin: m.$4, enAzYaprak: m.$5);
PcaSonuc _pcaIsi((Veri, List<String>, bool) m) => pca(m.$1, m.$2, standartla: m.$3);

class _SutunSec extends StatelessWidget {
  final String etiket;
  final List<String> secenekler;
  final String? deger;
  final ValueChanged<String?> degisti;
  const _SutunSec(this.etiket, this.secenekler, this.deger, this.degisti);

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: secenekler.contains(deger) ? deger : null,
        decoration: InputDecoration(labelText: etiket, helperText: secenekler.isEmpty ? 'Uygun sütun yok' : null),
        items: [for (final s in secenekler) DropdownMenuItem(value: s, child: Text(s))],
        onChanged: degisti,
      );
}

class _SutunlarSec extends StatelessWidget {
  final String etiket;
  final List<String> secenekler;
  final List<String> secili;
  final ValueChanged<List<String>> degisti;
  const _SutunlarSec(this.etiket, this.secenekler, this.secili, this.degisti);

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(labelText: etiket, helperText: secenekler.isEmpty ? 'Sayısal sütun yok' : null),
        child: Wrap(spacing: Bosluk.s, runSpacing: Bosluk.xs, children: [
          for (final s in secenekler)
            FilterChip(
              label: Text(s),
              selected: secili.contains(s),
              onSelected: (v) => degisti(v ? [...secili, s] : [for (final e in secili) if (e != s) e]),
            ),
        ]),
      );
}

/// Kaydırıcıyla tam sayı.
class _Tamsayi extends StatelessWidget {
  final String etiket;
  final int deger, enAz, enCok;
  final ValueChanged<int> degisti;
  const _Tamsayi(this.etiket, this.deger, this.enAz, this.enCok, this.degisti);

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text('$etiket: $deger')),
        Expanded(
          flex: 2,
          child: Slider(
            value: deger.toDouble(),
            min: enAz.toDouble(),
            max: enCok.toDouble(),
            divisions: enCok - enAz,
            label: '$deger',
            semanticFormatterCallback: (v) => '$etiket ${v.round()}',
            onChanged: (v) => degisti(v.round()),
          ),
        ),
      ]);
}

class _Tablo extends StatelessWidget {
  final List<String> basliklar;
  final List<List<String>> satirlar;
  const _Tablo(this.basliklar, this.satirlar);

  @override
  Widget build(BuildContext context) => Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: Bosluk.l,
            headingRowHeight: 40,
            dataRowMinHeight: 36,
            dataRowMaxHeight: 40,
            columns: [for (final (i, b) in basliklar.indexed) DataColumn(label: Text(b), numeric: i > 0)],
            rows: [
              for (final s in satirlar) DataRow(cells: [for (final h in s) DataCell(Text(h))]),
            ],
          ),
        ),
      );
}

/// Satır gerçek, sütun tahmin.
Widget _karmasiklikTablosu(List<Object> siniflar, List<List<int>> m) => _Tablo(
      ['Gerçek \\ Tahmin', for (final s in siniflar) '$s'],
      [for (final (i, s) in siniflar.indexed) ['$s', for (final v in m[i]) '$v']],
    );

String _yuzde(double v) => '%${sayi(100 * v, 1)}';

Widget _ozet(BuildContext context, List<String> satirlar) => Card(
      child: Padding(
        padding: const EdgeInsets.all(Bosluk.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final s in satirlar) Padding(padding: const EdgeInsets.only(bottom: Bosluk.xs), child: Text(s)),
        ]),
      ),
    );

/// Kümeleri ayırt etmek için renkler (renk körlüğüne dayanıklı Okabe-Ito paletinden).
const _kumeRenkleri = [
  Color(0xFF0072B2),
  Color(0xFFE69F00),
  Color(0xFF009E73),
  Color(0xFFCC79A7),
  Color(0xFF56B4E9),
  Color(0xFFD55E00),
  Color(0xFFF0E442),
  Color(0xFF000000),
];

Widget _sacilim(List<(double, double, int)> noktalar, String xAdi, String yAdi) {
  final xs = noktalar.map((p) => p.$1), ys = noktalar.map((p) => p.$2);
  final minX = xs.reduce(math.min), maxX = xs.reduce(math.max), minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
  double pay(double lo, double hi) => hi > lo ? (hi - lo) * .05 : 1;
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SizedBox(
      height: 260,
      child: grafikEtiketi('Saçılım grafiği: ${noktalar.length} nokta'
          '${noktalar.map((p) => p.$3).toSet().length > 1 ? ', ${noktalar.map((p) => p.$3).toSet().length} küme' : ''}; '
          '$xAdi ${sayi(minX)} ile ${sayi(maxX)}, $yAdi ${sayi(minY)} ile ${sayi(maxY)} arası.', ScatterChart(ScatterChartData(
        scatterSpots: [
          for (final (x, y, k) in noktalar)
            ScatterSpot(x, y, dotPainter: FlDotCirclePainter(radius: 4, color: _kumeRenkleri[k % _kumeRenkleri.length])),
        ],
        minX: minX - pay(minX, maxX),
        maxX: maxX + pay(minX, maxX),
        minY: minY - pay(minY, maxY),
        maxY: maxY + pay(minY, maxY),
        borderData: FlBorderData(show: false),
        scatterTouchData: ScatterTouchData(enabled: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(),
          rightTitles: AxisTitles(),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, minIncluded: false, maxIncluded: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, minIncluded: false, maxIncluded: false)),
        ),
      ))),
    ),
    Center(child: Text('Yatay: $xAdi   Dikey: $yAdi')),
  ]);
}

// ───────────────────────── Lojistik regresyon ─────────────────────────

class LojistikEkrani extends StatefulWidget {
  const LojistikEkrani({super.key});

  @override
  State<LojistikEkrani> createState() => _LojistikEkraniState();
}

class _LojistikEkraniState extends State<LojistikEkrani> with _Calistirici {
  final _veri = VeriDeposu.ornek.veri;
  String? _y;
  var _x = <String>[];
  LojistikSonuc? _s;

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return _YontemIskeleti(
      baslik: 'Lojistik regresyon',
      form: [
        _SutunSec('Sonuç (iki değerli)', _kategorikSutunlar(_veri, enCok: 2), _y, (v) => setState(() {
              _y = v;
              _x.remove(v);
            })),
        _SutunlarSec('Bağımsız değişkenler', _sayisalSutunlar(_veri).where((c) => c != _y).toList(), _x, (v) => setState(() => _x = v)),
      ],
      calistir: _y == null || _x.isEmpty
          ? null
          : () => kos(_lojistikIsi, (_veri, _y!, _x), (r) => _s = r),
      calisiyor: calisiyor,
      hata: hata,
      sonuc: s == null
          ? const []
          : [
              _ozet(context, [
                'Modellenen: P($_y = ${s.siniflar[1]}); karşılaştırma sınıfı ${s.siniflar[0]}.',
                'n = ${s.n}. Model ki-karesi: χ²(${s.sd}) = ${sayi(s.kiKare)}, ${pDegeri(s.p)}.',
                'McFadden R² = ${sayi(s.mcFadden, 3)}. Doğru sınıflama (eşik ,5): ${_yuzde(s.dogruluk)}.',
              ]),
              const BolumBasligi('KATSAYILAR'),
              _Tablo(['Değişken', 'B', 'SH', 'z', 'p', 'Odds oranı'], [
                for (final k in s.katsayilar)
                  [k.ad, sayi(k.b, 3), sayi(k.se, 3), sayi(k.z), k.p < .001 ? '< ,001' : sifirsiz(k.p, 3), sayi(k.oddsOrani, 3)],
              ]),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Bosluk.s),
                child: Text('Odds oranı: değişken bir birim artınca "${s.siniflar[1]}" olma odds\'unun kaç katına çıktığı.',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
              const BolumBasligi('KARMAŞIKLIK MATRİSİ'),
              _karmasiklikTablosu(s.siniflar, s.karmasiklik),
            ],
    );
  }
}

// ───────────────────────── k-ortalamalar ─────────────────────────

class KOrtalamalarEkrani extends StatefulWidget {
  const KOrtalamalarEkrani({super.key});

  @override
  State<KOrtalamalarEkrani> createState() => _KOrtalamalarEkraniState();
}

class _KOrtalamalarEkraniState extends State<KOrtalamalarEkrani> with _Calistirici {
  final _veri = VeriDeposu.ornek.veri;
  var _x = <String>[];
  var _k = 3;
  var _std = true;
  KOrtalamalarSonuc? _s;
  List<double> _dirsek = const [];

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final cs = Theme.of(context).colorScheme;
    return _YontemIskeleti(
      baslik: 'k-ortalamalar kümeleme',
      form: [
        _SutunlarSec('Değişkenler', _sayisalSutunlar(_veri), _x, (v) => setState(() => _x = v)),
        _Tamsayi('Küme sayısı (k)', _k, 2, 8, (v) => setState(() => _k = v)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Değişkenleri standartlaştır'),
          subtitle: const Text('Birimleri farklı değişkenlerde açık kalmalı'),
          value: _std,
          onChanged: (v) => setState(() => _std = v),
        ),
      ],
      calistir: _x.isEmpty
          ? null
          : () => kos(_kOrtIsi, (_veri, _x, _k, _std), (r) {
                _s = r?.$1;
                _dirsek = r?.$2 ?? const [];
              }),
      calisiyor: calisiyor,
      hata: hata,
      sonuc: s == null
          ? const []
          : [
              _ozet(context, [
                '${s.satirlar.length} gözlem $_k kümeye ayrıldı: ${s.boyutlar.indexed.map((e) => 'Küme ${e.$1 + 1}: ${e.$2}').join(', ')}.',
                'Kümelerin açıkladığı değişim (ara / toplam kareler): ${_yuzde(s.aciklanan)}.',
              ]),
              const BolumBasligi('KÜME MERKEZLERİ (ÖZGÜN BİRİMLER)'),
              _Tablo(['Küme', ..._x], [
                for (var c = 0; c < s.k; c++) ['Küme ${c + 1}', for (final v in s.merkezler[c]) sayi(v)],
              ]),
              if (_x.length >= 2) ...[
                const SizedBox(height: Bosluk.m),
                BolumBasligi('KÜMELER: ${_x[0]} – ${_x[1]}'),
                _sacilim([
                  for (final (i, r) in s.satirlar.indexed)
                    ((_veri[_x[0]]![r] as num).toDouble(), (_veri[_x[1]]![r] as num).toDouble(), s.etiketler[i]),
                ], _x[0], _x[1]),
                Wrap(spacing: Bosluk.m, children: [
                  for (var c = 0; c < s.k; c++)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.circle, size: 12, color: _kumeRenkleri[c % _kumeRenkleri.length]),
                      Text(' Küme ${c + 1}'),
                    ]),
                ]),
              ],
              if (_dirsek.length > 1) ...[
                const SizedBox(height: Bosluk.m),
                const BolumBasligi('DİRSEK GRAFİĞİ'),
                SizedBox(
                  height: 200,
                  child: grafikEtiketi('Dirsek grafiği, küme sayısına göre iç kareler toplamı: '
                      '${[for (final (i, v) in _dirsek.indexed) 'k = ${i + 1}: ${sayi(v)}'].join(', ')}.', LineChart(LineChartData(
                    minX: 1,
                    maxX: _dirsek.length.toDouble(),
                    minY: 0,
                    lineBarsData: [
                      LineChartBarData(
                        spots: [for (final (i, v) in _dirsek.indexed) FlSpot(i + 1.0, v)],
                        color: cs.primary,
                        barWidth: 2,
                      ),
                    ],
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, maxIncluded: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true, interval: 1, getTitlesWidget: (v, m) => Text('${v.round()}')),
                      ),
                    ),
                  ))),
                ),
                Text('Yatay: k, dikey: küme içi kareler toplamı. Eğrinin belirgin biçimde düzleştiği k iyi bir seçimdir.',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
    );
  }
}

// ───────────────────────── Karar ağacı ─────────────────────────

class KararAgaciEkrani extends StatefulWidget {
  const KararAgaciEkrani({super.key});

  @override
  State<KararAgaciEkrani> createState() => _KararAgaciEkraniState();
}

class _KararAgaciEkraniState extends State<KararAgaciEkrani> with _Calistirici {
  final _veri = VeriDeposu.ornek.veri;
  String? _y;
  var _x = <String>[];
  var _derinlik = 3, _yaprak = 5;
  AgacSonuc? _s;

  List<Widget> _dugum(AgacSonuc s, AgacDugumu d, int girinti, String kosul) {
    final tt = Theme.of(context).textTheme;
    final pay = EdgeInsets.only(left: girinti * 16.0, bottom: Bosluk.xs);
    if (d.yaprak) {
      return [
        Padding(
          padding: pay,
          child: Text('$kosul → ${s.siniflar[d.sinif]}  (n = ${d.n}, ${_yuzde(d.sayilar[d.sinif] / d.n)})',
              style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ),
      ];
    }
    final ad = s.degiskenler[d.degisken!], esik = sayi(d.esik!, 3);
    return [
      if (kosul.isNotEmpty) Padding(padding: pay, child: Text('$kosul  (n = ${d.n})')),
      ..._dugum(s, d.sol!, girinti + (kosul.isEmpty ? 0 : 1), '$ad ≤ $esik'),
      ..._dugum(s, d.sag!, girinti + (kosul.isEmpty ? 0 : 1), '$ad > $esik'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return _YontemIskeleti(
      baslik: 'Karar ağacı',
      form: [
        _SutunSec('Sonuç (sınıf)', _kategorikSutunlar(_veri), _y, (v) => setState(() {
              _y = v;
              _x.remove(v);
            })),
        _SutunlarSec('Bağımsız değişkenler', _sayisalSutunlar(_veri).where((c) => c != _y).toList(), _x, (v) => setState(() => _x = v)),
        _Tamsayi('En çok derinlik', _derinlik, 1, 6, (v) => setState(() => _derinlik = v)),
        _Tamsayi('Yapraktaki en az gözlem', _yaprak, 1, 30, (v) => setState(() => _yaprak = v)),
      ],
      calistir: _y == null || _x.isEmpty
          ? null
          : () => kos(_agacIsi, (_veri, _y!, _x, _derinlik, _yaprak), (r) => _s = r),
      calisiyor: calisiyor,
      hata: hata,
      sonuc: s == null
          ? const []
          : [
              _ozet(context, [
                'n = ${s.n}, ${s.yaprakSayisi} yaprak. Doğru sınıflama: ${_yuzde(s.dogruluk)}.',
                if (s.kok.yaprak) 'Hiçbir bölünme safsızlığı azaltmadı; tüm gözlemler "${s.siniflar[s.kok.sinif]}" diye tahmin edilir.',
              ]),
              const BolumBasligi('KURALLAR'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Bosluk.l),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _dugum(s, s.kok, 0, '')),
                ),
              ),
              const BolumBasligi('DEĞİŞKEN ÖNEMİ'),
              for (final (j, o) in s.onem.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: Bosluk.s),
                  child: Row(children: [
                    SizedBox(width: 110, child: Text(s.degiskenler[j], overflow: TextOverflow.ellipsis)),
                    Expanded(child: LinearProgressIndicator(value: o, minHeight: 8, semanticsLabel: '${s.degiskenler[j]} önemi')),
                    SizedBox(width: 56, child: Text(_yuzde(o), textAlign: TextAlign.end)),
                  ]),
                ),
              const BolumBasligi('KARMAŞIKLIK MATRİSİ'),
              _karmasiklikTablosu(s.siniflar, s.karmasiklik),
            ],
    );
  }
}

// ───────────────────────── PCA ─────────────────────────

class PcaEkrani extends StatefulWidget {
  const PcaEkrani({super.key});

  @override
  State<PcaEkrani> createState() => _PcaEkraniState();
}

class _PcaEkraniState extends State<PcaEkrani> with _Calistirici {
  final _veri = VeriDeposu.ornek.veri;
  var _x = <String>[];
  var _std = true;
  PcaSonuc? _s;

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final cs = Theme.of(context).colorScheme;
    return _YontemIskeleti(
      baslik: 'Temel bileşenler analizi',
      form: [
        _SutunlarSec('Değişkenler (en az 2)', _sayisalSutunlar(_veri), _x, (v) => setState(() => _x = v)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Korelasyon matrisiyle (standartlaştır)'),
          subtitle: const Text('Birimleri farklı değişkenlerde açık kalmalı'),
          value: _std,
          onChanged: (v) => setState(() => _std = v),
        ),
      ],
      calistir: _x.length < 2
          ? null
          : () => kos(_pcaIsi, (_veri, _x, _std), (r) => _s = r),
      calisiyor: calisiyor,
      hata: hata,
      sonuc: s == null
          ? const []
          : () {
              var kum = 0.0;
              final gosterilen = math.min(3, s.ozdegerler.length);
              return [
                _ozet(context, [
                  'n = ${s.n}. İlk iki bileşen değişimin ${_yuzde(s.oranlar[0] + s.oranlar[1])}\'ini açıklıyor.',
                  if (_std) 'Özdeğeri 1\'den büyük bileşen sayısı (Kaiser ölçütü): ${s.ozdegerler.where((o) => o > 1).length}.',
                ]),
                const BolumBasligi('AÇIKLANAN VARYANS'),
                _Tablo(['Bileşen', 'Özdeğer', 'Varyans', 'Birikimli'], [
                  for (final (b, o) in s.ozdegerler.indexed) ['BB${b + 1}', sayi(o, 3), _yuzde(s.oranlar[b]), _yuzde(kum += s.oranlar[b])],
                ]),
                const SizedBox(height: Bosluk.m),
                SizedBox(
                  height: 180,
                  child: grafikEtiketi('Açıklanan varyans çubuk grafiği: '
                      '${[for (final (b, o) in s.oranlar.indexed) 'BB${b + 1} ${_yuzde(o)}'].join(', ')}.', BarChart(BarChartData(
                    maxY: 100,
                    barGroups: [
                      for (final (b, o) in s.oranlar.indexed)
                        BarChartGroupData(x: b + 1, barRods: [BarChartRodData(toY: 100 * o, color: cs.primary, width: 18)]),
                    ],
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, interval: 25)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, m) => Text('BB${v.round()}')),
                      ),
                    ),
                  ))),
                ),
                Text('Her bileşenin açıkladığı varyans yüzdesi (yamaç grafiği).', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: Bosluk.m),
                BolumBasligi(_std ? 'BİLEŞEN YÜKLERİ (DEĞİŞKENLE KORELASYON)' : 'BİLEŞEN AĞIRLIKLARI'),
                _Tablo(['Değişken', for (var b = 0; b < gosterilen; b++) 'BB${b + 1}'], [
                  for (final (j, ad) in s.degiskenler.indexed)
                    [ad, for (var b = 0; b < gosterilen; b++) sayi(_std ? s.yuk(b, j) : s.vektorler[b][j], 3)],
                ]),
                const SizedBox(height: Bosluk.m),
                const BolumBasligi('BİLEŞEN PUANLARI'),
                _sacilim([for (final r in s.skorlar) (r[0], r[1], 0)], 'BB1', 'BB2'),
              ];
            }(),
    );
  }
}
