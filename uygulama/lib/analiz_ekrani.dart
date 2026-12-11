import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'cekirdek/bilesenler/durumlar.dart';
import 'sonuc_ekrani.dart';

/// Sunucudaki analiz listesini gösterir. Sunucuya yeni analiz eklenince burada kendiliğinden çıkar.
class AnalizListesi extends StatefulWidget {
  final Map<String, List<dynamic>> veri;
  const AnalizListesi({super.key, required this.veri});

  @override
  State<AnalizListesi> createState() => _AnalizListesiState();

  static IconData _ikon(String ad) => switch (ad) {
        'histogram' => Icons.bar_chart,
        'kutu' => Icons.candlestick_chart,
        'sacilim' => Icons.scatter_plot,
        'korelasyon' || 'regresyon' => Icons.show_chart,
        'tanimlayici' => Icons.table_chart,
        _ => Icons.science,
      };
}

class _AnalizListesiState extends State<AnalizListesi> {
  late Future<List<Map<String, dynamic>>> _liste = Api.analizler();

  @override
  Widget build(BuildContext context) {
    final veri = widget.veri;
    return Scaffold(
      appBar: AppBar(title: const Text('Analiz seç')),
      body: FutureBuilder(
        future: _liste,
        builder: (context, snap) {
          if (snap.hasError) {
            return HataDurumu(
              mesaj: snap.error.toString(),
              yenidenDene: () => setState(() => _liste = Api.analizler()),
            );
          }
          if (!snap.hasData) return Iskelet.liste();
          final liste = snap.data!;
          return ListView.builder(
            itemCount: liste.length,
            itemBuilder: (_, i) {
              final a = liste[i];
              return ListTile(
                leading: Icon(AnalizListesi._ikon(a['ad'] as String)),
                title: Text(a['baslik'] as String),
                subtitle: Text(a['aciklama'] as String),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => AnalizFormu(tanim: a, veri: veri))),
              );
            },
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
