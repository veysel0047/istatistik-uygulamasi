import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../cekirdek/ayarlar/ayarlar.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/hesap/hesaplayicilar.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../sonuc_ekrani.dart';
import 'tablolar.dart';

const hesaplayiciRengi = Color(0xFF2563EB);

/// Bir girdi alanı: sayı ya da seçenekler arasından seçim.
typedef Alan = ({String ad, String baslik, Object varsayilan, List<String>? secenekler});

Alan _sayi(String ad, String baslik, num v) => (ad: ad, baslik: baslik, varsayilan: v, secenekler: null);
Alan _secim(String ad, String baslik, List<String> s) => (ad: ad, baslik: baslik, varsayilan: s.first, secenekler: s);

typedef Satir = (String etiket, String deger);

class Hesaplayici {
  final String baslik, aciklama, bolum;
  final IconData ikon;
  final List<Alan> alanlar;

  /// Girdilerden sonuç satırları; geçersiz girdide [FormatException].
  final List<Satir> Function(Map<String, Object> g) hesapla;
  final String? not;

  const Hesaplayici({
    required this.baslik,
    required this.aciklama,
    required this.bolum,
    required this.ikon,
    required this.alanlar,
    required this.hesapla,
    this.not,
  });
}

String _b(double v) => SonucEkrani.bicim(v);
double _d(Map<String, Object> g, String k) => g[k] as double;

/// Tam sayı beklenen alanlar: ondalıklı girilirse sessizce yuvarlamak yerine uyarılır.
int _i(Map<String, Object> g, String k, String baslik) {
  final v = _d(g, k);
  if (v != v.roundToDouble()) throw FormatException('$baslik tam sayı olmalı');
  return v.toInt();
}

const _alfaSec = ['0.05', '0.01', '0.10'];
const _yonSec = ['Çift yönlü', 'Tek yönlü'];
final _turSec = [for (final t in TTestTuru.values) t.ad];
TTestTuru _tur(Map<String, Object> g) => TTestTuru.values.firstWhere((t) => t.ad == g['tur']);

final hesaplayicilar = <Hesaplayici>[
  Hesaplayici(
    bolum: 'GÜVEN ARALIĞI',
    baslik: 'Ortalama için güven aralığı',
    aciklama: 'Örneklem ortalaması, standart sapma ve n ile t tabanlı aralık',
    ikon: Icons.straighten,
    alanlar: [_sayi('ort', 'Ortalama (x̄)', 73), _sayi('s', 'Standart sapma (s)', 4.59), _sayi('n', 'n', 10), _sayi('guven', 'Güven düzeyi', 0.95)],
    hesapla: (g) {
      final r = ortalamaGuvenAraligi(_d(g, 'ort'), _d(g, 's'), _i(g, 'n', 'n'), _d(g, 'guven'));
      return [('Aralık', '[${_b(r.alt)} ; ${_b(r.ust)}]'), ('Hata payı (±)', _b(r.hataPayi))];
    },
    not: 'x̄ ± t(1 − α/2; n − 1) · s / √n',
  ),
  Hesaplayici(
    bolum: 'GÜVEN ARALIĞI',
    baslik: 'Oran için güven aralığı',
    aciklama: 'Başarı sayısı ve n ile Wilson skor aralığı',
    ikon: Icons.pie_chart_outline,
    alanlar: [_sayi('x', 'Başarı sayısı', 12), _sayi('n', 'n', 40), _sayi('guven', 'Güven düzeyi', 0.95)],
    hesapla: (g) {
      final r = oranGuvenAraligi(_i(g, 'x', 'Başarı sayısı'), _i(g, 'n', 'n'), _d(g, 'guven'));
      return [('Oran (p̂)', _b(r.oran)), ('Aralık', '[${_b(r.alt)} ; ${_b(r.ust)}]')];
    },
    not: 'Wilson aralığı, küçük örneklemde ve 0 ya da 1\'e yakın oranlarda klasik (Wald) aralıktan güvenilirdir.',
  ),
  Hesaplayici(
    bolum: 'ETKİ BÜYÜKLÜĞÜ',
    baslik: 'Cohen d ve Hedges g',
    aciklama: 'İki bağımsız grubun ortalama farkı, birleştirilmiş standart sapma cinsinden',
    ikon: Icons.compare_arrows,
    alanlar: [
      _sayi('m1', '1. grup ortalaması', 78), _sayi('s1', '1. grup std. sapması', 8), _sayi('n1', '1. grup n', 8),
      _sayi('m2', '2. grup ortalaması', 65), _sayi('s2', '2. grup std. sapması', 6), _sayi('n2', '2. grup n', 10),
    ],
    hesapla: (g) {
      final r = cohenD(_d(g, 'm1'), _d(g, 's1'), _i(g, 'n1', '1. grup n'), _d(g, 'm2'), _d(g, 's2'), _i(g, 'n2', '2. grup n'));
      return [
        ('Cohen d', _b(r.d)),
        ('Hedges g', _b(r.g)),
        ('Yorum', etkiYorumu(r.d, kucuk: .2, orta: .5, buyuk: .8)),
      ];
    },
    not: 'Yorum, Cohen\'in kaba ölçütleriyle (0,2 küçük, 0,5 orta, 0,8 büyük); alana göre değişebilir.',
  ),
  Hesaplayici(
    bolum: 'ETKİ BÜYÜKLÜĞÜ',
    baslik: 'Kısmi eta kare (η²)',
    aciklama: 'ANOVA\'nın F değeri ve serbestlik derecelerinden',
    ikon: Icons.stacked_bar_chart,
    alanlar: [_sayi('f', 'F', 13.48), _sayi('sd1', 'Etken sd (pay)', 2), _sayi('sd2', 'Hata sd (payda)', 12)],
    hesapla: (g) {
      final e = kismiEtaKare(_d(g, 'f'), _d(g, 'sd1'), _d(g, 'sd2'));
      return [('Kısmi η²', _b(e)), ('Yorum', etkiYorumu(e, kucuk: .01, orta: .06, buyuk: .14))];
    },
    not: 'η²ₚ = F · sd₁ / (F · sd₁ + sd₂). Tek yönlü ANOVA\'da η²\'ye eşittir. Ölçüt: 0,01 küçük, 0,06 orta, 0,14 büyük.',
  ),
  Hesaplayici(
    bolum: 'ETKİ BÜYÜKLÜĞÜ',
    baslik: 'Cramér V',
    aciklama: 'Ki-kare bağımsızlık testinin etki büyüklüğü',
    ikon: Icons.grid_on,
    alanlar: [_sayi('ki', 'χ²', 4.69), _sayi('n', 'Toplam gözlem (n)', 30), _sayi('r', 'Satır sayısı', 2), _sayi('c', 'Sütun sayısı', 2)],
    hesapla: (g) {
      final r = _i(g, 'r', 'Satır sayısı'), c = _i(g, 'c', 'Sütun sayısı');
      final v = cramerV(_d(g, 'ki'), _i(g, 'n', 'n'), r, c);
      // Cohen ölçütleri serbestlik derecesine göre küçülür: sd* = min(r, c) − 1.
      final sd = (r < c ? r : c) - 1;
      return [
        ('Cramér V', _b(v)),
        ('Yorum', etkiYorumu(v, kucuk: .1 / math.sqrt(sd), orta: .3 / math.sqrt(sd), buyuk: .5 / math.sqrt(sd))),
      ];
    },
    not: 'V = √(χ² / (n · (min(r, c) − 1))). 2 × 2 tabloda φ katsayısına eşittir.',
  ),
  Hesaplayici(
    bolum: 'GÜÇ VE ÖRNEKLEM',
    baslik: 't-testi için güç',
    aciklama: 'Etki büyüklüğü, n ve α verildiğinde etkiyi yakalama olasılığı',
    ikon: Icons.bolt,
    alanlar: [_secim('tur', 'Test', _turSec), _sayi('d', 'Etki büyüklüğü (d)', 0.5), _sayi('n', 'n (bağımsızda grup başına)', 30), _secim('alfa', 'α', _alfaSec), _secim('yon', 'Yön', _yonSec)],
    hesapla: (g) {
      final guc = tTestGucu(
          tur: _tur(g), d: _d(g, 'd'), n: _i(g, 'n', 'n'), alfa: double.parse(g['alfa'] as String), ciftYonlu: g['yon'] == _yonSec.first);
      return [('Güç (1 − β)', _b(guc)), ('II. tip hata (β)', _b(1 - guc))];
    },
    not: 'Merkezî olmayan t dağılımıyla tam hesap (G*Power ve statsmodels ile aynı). Genellikle 0,80 ve üzeri yeterli kabul edilir.',
  ),
  Hesaplayici(
    bolum: 'GÜÇ VE ÖRNEKLEM',
    baslik: 't-testi için örneklem büyüklüğü',
    aciklama: 'Hedef güce ulaşmak için gereken en küçük n',
    ikon: Icons.groups_outlined,
    alanlar: [_secim('tur', 'Test', _turSec), _sayi('d', 'Etki büyüklüğü (d)', 0.5), _sayi('guc', 'Hedef güç', 0.8), _secim('alfa', 'α', _alfaSec), _secim('yon', 'Yön', _yonSec)],
    hesapla: (g) {
      final tur = _tur(g);
      final r = tTestOrneklemBuyuklugu(
          tur: tur, d: _d(g, 'd'), guc: _d(g, 'guc'), alfa: double.parse(g['alfa'] as String), ciftYonlu: g['yon'] == _yonSec.first);
      return [
        if (tur == TTestTuru.bagimsiz) ...[('Grup başına n', '${r.n}'), ('Toplam n', '${2 * r.n}')] else ('n', '${r.n}'),
        ('Bu n ile güç', _b(r.guc)),
      ];
    },
    not: 'Tek yönlü testte etkinin beklenen yönde (d > 0) olduğu varsayılır.',
  ),
];

/// İstatistiksel Hesaplayıcılar modülünün giriş ekranı.
class HesaplayicilarEkrani extends StatelessWidget {
  const HesaplayicilarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final bolumler = <String, List<Hesaplayici>>{};
    for (final h in hesaplayicilar) {
      (bolumler[h.bolum] ??= []).add(h);
    }
    final ton = modulTonlari(context, hesaplayiciRengi);
    Widget satir(IconData ikon, String baslik, String aciklama, Widget Function() ekran) => Card(
          child: ListTile(
            leading: Icon(ikon, color: ton.primary),
            title: Text(baslik),
            subtitle: Text(aciklama),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ekran())),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistiksel Hesaplayıcılar')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.l, Bosluk.l, Bosluk.xxl), children: [
            for (final MapEntry(key: bolum, value: liste) in bolumler.entries) ...[
              BolumBasligi(bolum),
              for (final h in liste) satir(h.ikon, h.baslik, h.aciklama, () => HesaplayiciEkrani(h)),
              const SizedBox(height: Bosluk.l),
            ],
            const BolumBasligi('TABLOLAR'),
            satir(Icons.table_chart_outlined, 'Kritik değer tabloları', 'z, t, χ² ve F tabloları', () => const TablolarEkrani()),
          ]),
        ),
      ),
    );
  }
}

/// Tek bir hesaplayıcının formu; girdi değiştikçe sonucu yeniler.
class HesaplayiciEkrani extends StatefulWidget {
  final Hesaplayici h;
  const HesaplayiciEkrani(this.h, {super.key});

  @override
  State<HesaplayiciEkrani> createState() => _HesaplayiciEkraniState();
}

class _HesaplayiciEkraniState extends State<HesaplayiciEkrani> {
  late final _metin = {
    for (final a in widget.h.alanlar)
      if (a.secenekler == null) a.ad: TextEditingController(text: '${a.varsayilan}'),
  };
  late final _secim = {
    for (final a in widget.h.alanlar)
      if (a.secenekler != null) a.ad: a.varsayilan as String,
  };

  @override
  void dispose() {
    for (final k in _metin.values) {
      k.dispose();
    }
    super.dispose();
  }

  (List<Satir>?, String?) _hesapla() {
    final g = <String, Object>{..._secim};
    for (final a in widget.h.alanlar.where((a) => a.secenekler == null)) {
      final v = double.tryParse(_metin[a.ad]!.text.trim().replaceAll(',', '.'));
      if (v == null || !v.isFinite) return (null, '"${a.baslik}" için bir sayı gir');
      g[a.ad] = v;
    }
    try {
      return (widget.h.hesapla(g), null);
    } on FormatException catch (e) {
      return (null, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.h;
    final tt = Theme.of(context).textTheme;
    final ton = modulTonlari(context, hesaplayiciRengi);
    return Scaffold(
      appBar: AppBar(title: Text(h.baslik)),
      body: ListenableBuilder(
        listenable: Ayarlar.ornek,
        builder: (context, _) {
          final (sonuc, hata) = _hesapla();
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.l, Bosluk.l, Bosluk.xxl), children: [
                Text(h.aciklama),
                const SizedBox(height: Bosluk.l),
                for (final a in h.alanlar) ...[
                  if (a.secenekler case final s?)
                    s.length <= 3
                        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Text(a.baslik, style: tt.labelMedium),
                            const SizedBox(height: Bosluk.xs),
                            SegmentedButton<String>(
                              showSelectedIcon: false,
                              segments: [for (final e in s) ButtonSegment(value: e, label: Text(e))],
                              selected: {_secim[a.ad]!},
                              onSelectionChanged: (y) => setState(() => _secim[a.ad] = y.first),
                            ),
                          ])
                        : DropdownButtonFormField<String>(
                            initialValue: _secim[a.ad],
                            decoration: InputDecoration(labelText: a.baslik),
                            items: [for (final e in s) DropdownMenuItem(value: e, child: Text(e))],
                            onChanged: (y) => setState(() => _secim[a.ad] = y!),
                          )
                  else
                    TextField(
                      controller: _metin[a.ad],
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: InputDecoration(labelText: a.baslik),
                      onChanged: (_) => setState(() {}),
                    ),
                  const SizedBox(height: Bosluk.m),
                ],
                Card(
                  color: ton.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(Bosluk.l),
                    child: hata != null
                        ? Row(children: [
                            Icon(Icons.error_outline, color: ton.onPrimaryContainer),
                            const SizedBox(width: Bosluk.m),
                            Expanded(child: Text(hata, style: TextStyle(color: ton.onPrimaryContainer))),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            for (final (etiket, deger) in sonuc!)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: Bosluk.xs),
                                // Etiket üstte, değer altta: uzun aralıklar dar ekranda taşmasın.
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(etiket, style: tt.bodyMedium?.copyWith(color: ton.onPrimaryContainer)),
                                  // Uzun basıp kopyalama alanı en az 48 dp.
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 48),
                                    child: SelectableText(deger,
                                        style: tt.titleLarge?.copyWith(
                                            color: ton.onPrimaryContainer, fontFeatures: const [FontFeature.tabularFigures()])),
                                  ),
                                ]),
                              ),
                          ]),
                  ),
                ),
                if (h.not case final n?) ...[
                  const SizedBox(height: Bosluk.s),
                  Text(n, style: tt.bodySmall),
                ],
              ]),
            ),
          );
        },
      ),
    );
  }
}
