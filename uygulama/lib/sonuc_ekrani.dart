import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cekirdek/ayarlar/ayarlar.dart';
import 'cekirdek/grafik/grafik_cizimleri.dart';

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
    'carpiklik': 'Çarpıklık (G1)',
    'basiklik': 'Basıklık (G2)',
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
    'cohen_d': 'Cohen d',
    'cohen_dz': 'Cohen dz',
    'eta_kare': 'η²',
    'sd1': 'sd (gruplar arası)',
    'sd2': 'sd (gruplar içi)',
    'duzeltme': 'Düzeltme',
    'en_kucuk_beklenen': 'En küçük beklenen frekans',
    'guven': 'Güven düzeyi',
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
    if (grafikCiz(sonuc) case final g?) {
      govde.add(Card(
        child: Padding(padding: const EdgeInsets.fromLTRB(8, 16, 16, 8), child: SizedBox(height: 280, child: g)),
      ));
    }

    if (sonuc['yorum'] != null) {
      govde.add(Card(
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: Padding(padding: const EdgeInsets.all(16), child: Text(sonuc['yorum'] as String)),
      ));
    }

    if (sonuc['uyari'] case final String uyari) {
      final cs = Theme.of(context).colorScheme;
      govde.add(Card(
        color: cs.errorContainer,
        child: ListTile(
          leading: Icon(Icons.warning_amber_rounded, color: cs.onErrorContainer),
          title: Text(uyari, style: TextStyle(color: cs.onErrorContainer)),
        ),
      ));
    }

    // Tek değerler
    final tekler = sonuc.entries
        .where((e) => e.value is num || e.value is String)
        .where((e) => !const {'yorum', 'grafik', 'uyari', 'guven'}.contains(e.key));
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
        ['Değişken', 'Katsayı', 'Std. hata', 't', 'p', '%${bicim(100 * ((sonuc['guven'] ?? .95) as num))} GA'],
        for (final k in (sonuc['katsayilar'] as List).cast<Map<String, dynamic>>())
          [
            k['degisken'] == 'const' ? 'Sabit' : k['degisken'].toString(),
            bicim(k['katsayi']),
            bicim(k['std_hata']),
            bicim(k['t']),
            bicim(k['p']),
            '[${bicim(k['alt_ga'])}, ${bicim(k['ust_ga'])}]',
          ],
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
