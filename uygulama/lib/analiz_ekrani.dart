import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'cekirdek/ayarlar/tercihler.dart';
import 'cekirdek/bilesenler/durumlar.dart';
import 'cekirdek/depolama/veri_deposu.dart';
import 'kabuk.dart';
import 'sonuc_ekrani.dart';

IconData analizIkonu(String ad) => switch (ad) {
      'histogram' => Icons.bar_chart,
      'kutu' => Icons.candlestick_chart,
      'sacilim' => Icons.scatter_plot,
      'korelasyon' || 'regresyon' => Icons.show_chart,
      'tanimlayici' => Icons.table_chart,
      _ => Icons.science,
    };

/// Analiz formunu açar. Veri yoksa açmaz, Veri sekmesine götüren bir uyarı gösterir.
void analizAc(BuildContext context, Map<String, dynamic> tanim) {
  final veri = VeriDeposu.ornek.veri;
  if (veri.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Analiz için önce veri ekle'),
        action: SnackBarAction(label: 'Veri ekle', onPressed: () => Kabuk.sekme.value = Sekme.veri.index),
      ));
    return;
  }
  Navigator.push(context, MaterialPageRoute(builder: (_) => AnalizFormu(tanim: tanim, veri: veri)));
}

/// Adı bilinen analizi açar (favoriler, son kullanılanlar, arama). Tanımı sunucunun listesinden alır.
Future<void> analizAcAdla(BuildContext context, String ad) async {
  final mesajci = ScaffoldMessenger.of(context);
  try {
    final tanim = (await Api.katalog()).where((a) => a['ad'] == ad).firstOrNull;
    if (!context.mounted) return;
    if (tanim == null) {
      mesajci.showSnackBar(const SnackBar(content: Text('Bu analiz sunucuda artık yok')));
    } else {
      analizAc(context, tanim);
    }
  } catch (e) {
    mesajci.showSnackBar(SnackBar(content: Text(e.toString())));
  }
}

/// Sunucudaki analiz listesini gösterir. Sunucuya yeni analiz eklenince burada kendiliğinden çıkar.
/// [yalniz] verilirse yalnız o analizler listelenir (ör. Grafik Stüdyosu).
class AnalizListesi extends StatefulWidget {
  final String baslik;
  final Set<String>? yalniz;
  const AnalizListesi({super.key, this.baslik = 'Analiz Merkezi', this.yalniz});

  @override
  State<AnalizListesi> createState() => _AnalizListesiState();
}

class _AnalizListesiState extends State<AnalizListesi> {
  late Future<List<Map<String, dynamic>>> _liste = Api.katalog();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.baslik)),
      body: FutureBuilder(
        future: _liste,
        builder: (context, snap) {
          if (snap.hasError) {
            return HataDurumu(
              mesaj: snap.error.toString(),
              yenidenDene: () => setState(() => _liste = Api.katalog(yenile: true)),
            );
          }
          if (!snap.hasData) return Iskelet.liste();
          final liste = [
            for (final a in snap.data!)
              if (widget.yalniz?.contains(a['ad']) ?? true) a,
          ];
          return ListenableBuilder(
            listenable: Tercihler.ornek,
            builder: (context, _) => ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: liste.length,
              itemBuilder: (_, i) {
                final a = liste[i];
                final ad = a['ad'] as String, baslik = a['baslik'] as String;
                final favori = Tercihler.ornek.favoriMi(ad);
                return ListTile(
                  leading: Icon(analizIkonu(ad)),
                  title: Text(baslik),
                  subtitle: Text(a['aciklama'] as String),
                  trailing: IconButton(
                    tooltip: favori ? 'Favorilerden çıkar' : 'Favorilere ekle',
                    isSelected: favori,
                    icon: const Icon(Icons.star_outline_rounded),
                    selectedIcon: Icon(Icons.star_rounded, color: Theme.of(context).colorScheme.tertiary),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Tercihler.ornek.favoriDegistir(ad, baslik);
                    },
                  ),
                  onTap: () => analizAc(context, a),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Analizin parametrelerini, sunucudan gelen tanıma göre otomatik oluşturulan formla sorar.
class AnalizFormu extends StatefulWidget {
  final Map<String, dynamic> tanim;
  final Map<String, List<dynamic>> veri;
  const AnalizFormu({super.key, required this.tanim, required this.veri});

  @override
  State<AnalizFormu> createState() => _AnalizFormuState();
}

class _AnalizFormuState extends State<AnalizFormu> {
  final Map<String, dynamic> degerler = {};
  bool calisiyor = false;

  List<Map<String, dynamic>> get parametreler =>
      (widget.tanim['parametreler'] as List).cast<Map<String, dynamic>>();

  @override
  void initState() {
    super.initState();
    final sutunlar = widget.veri.keys.toList();
    var sira = 0;
    for (final p in parametreler) {
      switch (p['tur']) {
        case 'sutun':
          degerler[p['ad']] = sutunlar[sira++ % sutunlar.length];
        case 'sutunlar':
          degerler[p['ad']] = <String>[];
        case 'secim':
          degerler[p['ad']] = (p['secenekler'] as List).first;
        case 'sayi':
          degerler[p['ad']] = p['ad'] == 'kutu_sayisi' ? 10 : 0;
      }
    }
  }

  Future<void> _calistir() async {
    for (final p in parametreler) {
      if (p['tur'] == 'sutunlar' && (degerler[p['ad']] as List).isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('"${p['baslik']}" için en az bir sütun seç')));
        return;
      }
    }
    HapticFeedback.lightImpact();
    setState(() => calisiyor = true);
    try {
      final sonuc = await Api.analiz(widget.tanim['ad'] as String, widget.veri, degerler);
      Tercihler.ornek.kullanildi(widget.tanim['ad'] as String, widget.tanim['baslik'] as String);
      if (!mounted) return;
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => SonucEkrani(baslik: widget.tanim['baslik'] as String, sonuc: sonuc)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => calisiyor = false);
    }
  }

  Widget _alan(Map<String, dynamic> p) {
    final ad = p['ad'] as String;
    final baslik = p['baslik'] as String;
    final sutunlar = widget.veri.keys.toList();
    switch (p['tur']) {
      case 'sutun':
        return DropdownButtonFormField<String>(
          initialValue: degerler[ad] as String,
          decoration: InputDecoration(labelText: baslik),
          items: [for (final s in sutunlar) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (v) => setState(() => degerler[ad] = v),
        );
      case 'sutunlar':
        final secili = degerler[ad] as List<String>;
        return InputDecorator(
          decoration: InputDecoration(labelText: baslik, border: InputBorder.none),
          child: Wrap(spacing: 8, children: [
            for (final s in sutunlar)
              FilterChip(
                label: Text(s),
                selected: secili.contains(s),
                onSelected: (v) => setState(() => v ? secili.add(s) : secili.remove(s)),
              ),
          ]),
        );
      case 'secim':
        return DropdownButtonFormField<String>(
          initialValue: degerler[ad] as String,
          decoration: InputDecoration(labelText: baslik),
          items: [for (final s in (p['secenekler'] as List).cast<String>()) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (v) => setState(() => degerler[ad] = v),
        );
      default:
        return TextFormField(
          initialValue: '${degerler[ad]}',
          decoration: InputDecoration(labelText: baslik),
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          onChanged: (v) => degerler[ad] = num.tryParse(v.replaceAll(',', '.')) ?? 0,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.tanim['baslik'] as String)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(widget.tanim['aciklama'] as String),
        const SizedBox(height: 16),
        for (final p in parametreler) Padding(padding: const EdgeInsets.only(bottom: 16), child: _alan(p)),
        FilledButton.icon(
          onPressed: calisiyor ? null : _calistir,
          icon: calisiyor
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow),
          label: const Text('Hesapla'),
        ),
      ]),
    );
  }
}
