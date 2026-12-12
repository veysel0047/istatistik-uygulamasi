import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'cekirdek/ayarlar/ayarlar.dart';
import 'cekirdek/ayarlar/tercihler.dart';
import 'cekirdek/bilesenler/bolum_basligi.dart';
import 'cekirdek/bilesenler/durumlar.dart';
import 'cekirdek/depolama/veri_deposu.dart';
import 'cekirdek/hesap/analizler.dart';
import 'cekirdek/hesap/arka_plan.dart';
import 'cekirdek/rapor/apa.dart';
import 'cekirdek/tasarim/tokenlar.dart';
import 'kabuk.dart';
import 'moduller/yontem_detay/yontem_detay.dart';
import 'sonuc_ekrani.dart';

IconData analizIkonu(String ad) => switch (ad) {
      'histogram' => Icons.bar_chart,
      'kutu' => Icons.candlestick_chart,
      'sacilim' => Icons.scatter_plot,
      'korelasyon' || 'regresyon' => Icons.show_chart,
      'tanimlayici' => Icons.table_chart,
      _ => Icons.science,
    };

/// Aramada büyük/küçük harf ve Türkçe karakter farkını yok sayar ("İLİŞKİ" ~ "iliski").
String sadelestir(String s) => s
    .replaceAll('İ', 'i')
    .replaceAll('I', 'ı')
    .toLowerCase()
    .replaceAll('ı', 'i')
    .replaceAll('ş', 's')
    .replaceAll('ğ', 'g')
    .replaceAll('ü', 'u')
    .replaceAll('ö', 'o')
    .replaceAll('ç', 'c');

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

/// Adı bilinen analizi açar (favoriler, son kullanılanlar, arama).
void analizAcAdla(BuildContext context, String ad) {
  final tanim = yerelKatalog.where((a) => a['ad'] == ad).firstOrNull;
  if (tanim == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bu analiz artık yok')));
  } else {
    analizAc(context, tanim);
  }
}

/// Analizleri kategorilere ayrılmış, aranabilir liste olarak gösterir. Hesaplar telefonda yapılır.
class AnalizListesi extends StatefulWidget {
  const AnalizListesi({super.key});

  @override
  State<AnalizListesi> createState() => _AnalizListesiState();
}

class _AnalizListesiState extends State<AnalizListesi> {
  String _arama = '';

  @override
  Widget build(BuildContext context) {
    final q = sadelestir(_arama.trim());
    final liste = [
      for (final a in yerelKatalog)
        if (q.isEmpty || sadelestir('${a['baslik']} ${a['aciklama']} ${a['kategori']}').contains(q))
          a,
    ];
    final kategoriler = {for (final a in liste) a['kategori'] as String};
    return Scaffold(
      appBar: AppBar(title: const Text('Analiz Merkezi')),
      body: ListenableBuilder(
        listenable: Tercihler.ornek,
        builder: (context, _) => ListView(padding: const EdgeInsets.only(bottom: 88), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.xs, Bosluk.l, Bosluk.s),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Bu listede ara', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _arama = v),
            ),
          ),
          if (liste.isEmpty)
            const BosDurum(ikon: Icons.search_off, baslik: 'Sonuç yok', aciklama: 'Başka bir sözcükle dene.'),
          for (final k in kategoriler) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.l, Bosluk.l, Bosluk.xs),
              child: BolumBasligi(_buyukHarf(k)),
            ),
            for (final a in liste)
              if (a['kategori'] == k) _satir(context, a),
          ],
        ]),
      ),
    );
  }

  // Dart'ın toUpperCase'i Türkçe i/İ'yi bilmez.
  static String _buyukHarf(String s) => s.replaceAll('i', 'İ').toUpperCase();

  Widget _satir(BuildContext context, Map<String, dynamic> a) {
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
  }
}

/// Analizin parametrelerini, analiz tanımına göre otomatik oluşturulan formla sorar.
class AnalizFormu extends StatefulWidget {
  final Map<String, dynamic> tanim;
  final Map<String, List<dynamic>> veri;
  const AnalizFormu({super.key, required this.tanim, required this.veri});

  @override
  State<AnalizFormu> createState() => _AnalizFormuState();
}

/// Analiz ve APA raporu; büyük veride ayrı isolate'te çalışır.
({Map<String, dynamic> sonuc, Map<String, dynamic>? rapor}) _analizIsi(
    ({String ad, String baslik, Map<String, List<dynamic>> veri, Map<String, dynamic> p}) m) {
  final sonuc = hesapla(m.ad, m.veri, m.p);
  Map<String, dynamic>? rapor;
  try {
    rapor = apaRaporu(m.ad, m.baslik, m.veri, m.p, sonuc).toJson();
  } catch (_) {
    // Rapor üretilemezse (ör. NaN içeren sonuç) analiz yine gösterilir; yalnız Rapor Merkezi'nde yer almaz.
  }
  return (sonuc: sonuc, rapor: rapor);
}

class _AnalizFormuState extends State<AnalizFormu> {
  final Map<String, dynamic> degerler = {};
  var _calisiyor = false;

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
        case 'alfa':
          degerler[p['ad']] = Ayarlar.ornek.alfa;
        case 'sayi':
          degerler[p['ad']] = p['ad'] == 'kutu_sayisi' ? Ayarlar.ornek.histogramKutu : 0;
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
    final ad = widget.tanim['ad'] as String, baslik = widget.tanim['baslik'] as String;
    setState(() => _calisiyor = true);
    final ({Map<String, dynamic> sonuc, Map<String, dynamic>? rapor}) r;
    try {
      r = await arkaPlanda(_analizIsi, (ad: ad, baslik: baslik, veri: widget.veri, p: Map.of(degerler)),
          satir: satirSayisi(widget.veri));
    } on AnalizHatasi catch (e) {
      if (!mounted) return;
      setState(() => _calisiyor = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mesaj)));
      return;
    }
    if (!mounted) return;
    setState(() => _calisiyor = false);
    Tercihler.ornek.kullanildi(ad, baslik, sonuc: r.sonuc, rapor: r.rapor);
    Navigator.push(context, MaterialPageRoute(builder: (_) => SonucEkrani(baslik: baslik, sonuc: r.sonuc)));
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
      case 'alfa':
        return InputDecorator(
          decoration: InputDecoration(labelText: baslik, border: InputBorder.none),
          child: SegmentedButton<double>(
            segments: [for (final a in alfaSecenekleri) ButtonSegment(value: a, label: Text('$a'))],
            selected: {degerler[ad] as double},
            onSelectionChanged: (s) => setState(() => degerler[ad] = s.first),
          ),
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
      appBar: AppBar(title: Text(widget.tanim['baslik'] as String), actions: [
        IconButton(
          tooltip: 'Yöntem hakkında',
          icon: const Icon(Icons.menu_book_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => YontemDetay(tanim: widget.tanim))),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(widget.tanim['aciklama'] as String),
        const SizedBox(height: 16),
        for (final p in parametreler) Padding(padding: const EdgeInsets.only(bottom: 16), child: _alan(p)),
        FilledButton.icon(
          onPressed: _calisiyor ? null : _calistir,
          icon: _calisiyor
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow),
          label: Text(_calisiyor ? 'Hesaplanıyor…' : 'Hesapla'),
        ),
        const SizedBox(height: Bosluk.s),
        Text('Hesap bu cihazda yapılır; veri hiçbir yere gönderilmez.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}
