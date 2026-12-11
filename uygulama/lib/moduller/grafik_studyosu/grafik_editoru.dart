import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../cekirdek/ayarlar/ayarlar.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/grafik/grafik_cizimleri.dart';
import '../../cekirdek/hesap/analizler.dart';
import '../../cekirdek/tasarim/tema.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../cekirdek/veri/veri_islemleri.dart' show sayisalMi;

/// Dışa aktarma oranları (genişlik / yükseklik).
const cikisOranlari = {'4:3': 4 / 3, '16:9': 16 / 9, '1:1': 1.0};
const cikisGenislikleri = [1200, 1800, 2400];

/// [anahtar]'daki RepaintBoundary'yi [genislik] piksel genişlikte PNG'ye çevirir.
Future<Uint8List> grafigiPngYap(GlobalKey anahtar, int genislik) async {
  final sinir = anahtar.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final resim = await sinir.toImage(pixelRatio: genislik / sinir.size.width);
  final veri = await resim.toByteData(format: ui.ImageByteFormat.png);
  resim.dispose();
  return veri!.buffer.asUint8List();
}

/// Bir grafiği veri seçimi, görünüm ayarları ve PNG dışa aktarmayla düzenler; önizleme canlıdır.
class GrafikEditoru extends StatefulWidget {
  final Map<String, dynamic> tanim;
  const GrafikEditoru({super.key, required this.tanim});

  @override
  State<GrafikEditoru> createState() => _GrafikEditoruState();
}

class _GrafikEditoruState extends State<GrafikEditoru> {
  final _parametreler = <String, dynamic>{};
  var _stil = const GrafikStili();
  final _yakinlastirma = TransformationController();
  final _cizimAnahtari = GlobalKey();
  var _oran = '4:3';
  var _genislik = cikisGenislikleri.first;
  var _acikZemin = true;
  var _kaydediliyor = false;

  List<Map<String, dynamic>> get _tanimParametreleri => (widget.tanim['parametreler'] as List).cast<Map<String, dynamic>>();

  @override
  void initState() {
    super.initState();
    final veri = VeriDeposu.ornek.veri;
    final sayisal = [for (final MapEntry(:key, :value) in veri.entries) if (sayisalMi(value)) key];
    final sutunlar = sayisal.isEmpty ? veri.keys.toList() : sayisal;
    var sira = 0;
    for (final p in _tanimParametreleri) {
      _parametreler[p['ad'] as String] = switch (p['tur']) {
        'sutun' => sutunlar[sira++ % sutunlar.length],
        'sutunlar' => <String>[sutunlar.first],
        'sayi' => p['ad'] == 'kutu_sayisi' ? Ayarlar.ornek.histogramKutu : 0,
        _ => null,
      };
    }
  }

  @override
  void dispose() {
    _yakinlastirma.dispose();
    super.dispose();
  }

  /// Eksen adı boşsa seçilen sütunlardan önerilir (önizlemede de bu görünür).
  GrafikStili get _etkinStil {
    final p = _parametreler;
    final (x, y) = switch (widget.tanim['ad']) {
      'histogram' => ('${p['sutun']}', 'Frekans'),
      'sacilim' => ('${p['x']}', '${p['y']}'),
      _ => ('', ''),
    };
    return _stil.copyWith(xAdi: _stil.xAdi.isEmpty ? x : null, yAdi: _stil.yAdi.isEmpty ? y : null);
  }

  Future<void> _kaydet() async {
    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _kaydediliyor = true);
    try {
      final png = await grafigiPngYap(_cizimAnahtari, _genislik);
      final ad = '${(_stil.baslik.isEmpty ? widget.tanim['ad'] as String : _stil.baslik).replaceAll(RegExp(r'[^\w-]+'), '_')}.png';
      final yer = await FilePicker.saveFile(fileName: ad, bytes: png, mimeType: 'image/png');
      if (yer != null) mesajci.showSnackBar(SnackBar(content: Text('$ad kaydedildi')));
    } catch (e) {
      mesajci.showSnackBar(SnackBar(content: Text('PNG kaydedilemedi: $e')));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final veri = VeriDeposu.ornek.veri;
    Map<String, dynamic>? sonuc;
    String? hata;
    try {
      sonuc = hesapla(widget.tanim['ad'] as String, veri, _parametreler);
    } on AnalizHatasi catch (e) {
      hata = e.mesaj;
    }
    final cizim = sonuc == null ? null : grafikCiz(sonuc, stil: _etkinStil, yakinlastirma: _yakinlastirma);
    final onizleme = AspectRatio(
      aspectRatio: cikisOranlari[_oran]!,
      child: hata != null
          ? Card(child: Center(child: Padding(padding: const EdgeInsets.all(Bosluk.l), child: Text(hata, textAlign: TextAlign.center))))
          : RepaintBoundary(
              key: _cizimAnahtari,
              // Açık zemin: yayın ve sunum için koyu temada da beyaz arka planlı çıktı.
              child: Theme(
                data: _acikZemin ? Tema.olustur(Brightness.light, tohum: Ayarlar.ornek.vurgu) : Theme.of(context),
                child: Builder(
                  builder: (context) => ColoredBox(
                    color: Theme.of(context).colorScheme.surface,
                    child: Padding(padding: const EdgeInsets.fromLTRB(Bosluk.s, Bosluk.m, Bosluk.l, Bosluk.s), child: cizim),
                  ),
                ),
              ),
            ),
    );
    final panel = _panel(context, veri);
    return Scaffold(
      appBar: AppBar(title: Text(widget.tanim['baslik'] as String), actions: [
        IconButton(
          tooltip: 'Yakınlaştırmayı sıfırla',
          icon: const Icon(Icons.zoom_out_map),
          onPressed: () => _yakinlastirma.value = Matrix4.identity(),
        ),
        Padding(
          padding: const EdgeInsets.only(right: Bosluk.m),
          child: FilledButton.icon(
            onPressed: hata != null || _kaydediliyor ? null : _kaydet,
            icon: const Icon(Icons.download, size: 18),
            label: const Text('PNG'),
          ),
        ),
      ]),
      body: LayoutBuilder(builder: (context, c) {
        final ipucu = Text(
          'İki parmakla (ya da Ctrl + tekerlek) yakınlaştır, sürükleyerek kaydır; değeri görmek için dokun.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        );
        // Geniş ekranda önizleme solda, ayarlar sağda; dar ekranda önizleme üstte sabit, ayarlar kayar.
        if (c.maxWidth >= 900) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(Bosluk.l),
                child: Column(children: [onizleme, const SizedBox(height: Bosluk.s), ipucu]),
              ),
            ),
            SizedBox(width: 360, child: panel),
          ]);
        }
        return Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(Bosluk.m, Bosluk.s, Bosluk.m, 0), child: onizleme),
          Padding(padding: const EdgeInsets.all(Bosluk.xs), child: ipucu),
          const Divider(height: 1),
          Expanded(child: panel),
        ]);
      }),
    );
  }

  Widget _panel(BuildContext context, Map<String, List<dynamic>> veri) {
    final etkin = _etkinStil;
    final sacilim = widget.tanim['ad'] == 'sacilim';
    void stil(GrafikStili s) => setState(() => _stil = s);
    return ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
      const BolumBasligi('VERİ'),
      for (final p in _tanimParametreleri) Padding(padding: const EdgeInsets.only(bottom: Bosluk.m), child: _parametreAlani(p, veri)),
      const BolumBasligi('METİN'),
      _MetinAlani(etiket: 'Başlık', ipucu: 'ör. Boy dağılımı', deger: _stil.baslik, degisti: (v) => stil(_stil.copyWith(baslik: v))),
      _MetinAlani(etiket: 'X ekseni adı', ipucu: etkin.xAdi, deger: _stil.xAdi, degisti: (v) => stil(_stil.copyWith(xAdi: v))),
      _MetinAlani(etiket: 'Y ekseni adı', ipucu: etkin.yAdi, deger: _stil.yAdi, degisti: (v) => stil(_stil.copyWith(yAdi: v))),
      const BolumBasligi('GÖRÜNÜM'),
      Wrap(spacing: Bosluk.s, runSpacing: Bosluk.s, children: [
        ChoiceChip(label: const Text('Tema'), selected: _stil.renk == null, onSelected: (_) => stil(_stil.copyWith(renk: () => null))),
        for (final (ad, renk) in vurguRenkleri)
          ChoiceChip(
            avatar: CircleAvatar(backgroundColor: renk),
            label: Text(ad),
            selected: _stil.renk == renk,
            onSelected: (_) => stil(_stil.copyWith(renk: () => renk)),
          ),
      ]),
      const SizedBox(height: Bosluk.m),
      _Kaydirici(etiket: 'Çizgi kalınlığı', deger: _stil.cizgi, min: .5, max: 5, degisti: (v) => stil(_stil.copyWith(cizgi: v))),
      if (widget.tanim['ad'] != 'histogram')
        _Kaydirici(etiket: 'Nokta boyutu', deger: _stil.nokta, min: 2, max: 8, degisti: (v) => stil(_stil.copyWith(nokta: v))),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Izgara çizgileri'),
        value: _stil.izgara,
        onChanged: (v) => stil(_stil.copyWith(izgara: v)),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Gösterge'),
        value: _stil.gosterge,
        onChanged: (v) => stil(_stil.copyWith(gosterge: v)),
      ),
      if (sacilim)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Regresyon doğrusu'),
          value: _stil.regresyonGoster,
          onChanged: (v) => stil(_stil.copyWith(regresyon: v)),
        ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Açık zemin'),
        subtitle: const Text('Koyu temada da beyaz arka planla çizer ve kaydeder'),
        value: _acikZemin,
        onChanged: (v) => setState(() => _acikZemin = v),
      ),
      const SizedBox(height: Bosluk.m),
      const BolumBasligi('DIŞA AKTAR'),
      SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [for (final o in cikisOranlari.keys) ButtonSegment(value: o, label: Text(o))],
        selected: {_oran},
        onSelectionChanged: (s) => setState(() => _oran = s.first),
      ),
      const SizedBox(height: Bosluk.s),
      SegmentedButton<int>(
        showSelectedIcon: false,
        segments: [for (final g in cikisGenislikleri) ButtonSegment(value: g, label: Text('$g px'))],
        selected: {_genislik},
        onSelectionChanged: (s) => setState(() => _genislik = s.first),
      ),
      const SizedBox(height: Bosluk.s),
      Text(
        'Çıktı: $_genislik × ${(_genislik / cikisOranlari[_oran]!).round()} piksel, önizlemede görünen hâliyle (yakınlaştırma dahil).',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ]);
  }

  Widget _parametreAlani(Map<String, dynamic> p, Map<String, List<dynamic>> veri) {
    final ad = p['ad'] as String, baslik = p['baslik'] as String;
    final sutunlar = veri.keys.toList();
    switch (p['tur']) {
      case 'sutun':
        return DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _parametreler[ad] as String,
          decoration: InputDecoration(labelText: baslik),
          items: [for (final s in sutunlar) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (v) => setState(() => _parametreler[ad] = v),
        );
      case 'sutunlar':
        final secili = _parametreler[ad] as List<String>;
        return InputDecorator(
          decoration: InputDecoration(labelText: baslik, border: InputBorder.none),
          child: Wrap(spacing: Bosluk.s, children: [
            for (final s in sutunlar)
              FilterChip(
                label: Text(s),
                selected: secili.contains(s),
                // Son sütun bırakılamaz: boş grafik yerine en az bir kutu kalsın.
                onSelected: (v) => setState(() => v ? secili.add(s) : (secili.length > 1 ? secili.remove(s) : null)),
              ),
          ]),
        );
      default:
        return _Kaydirici(
          etiket: baslik,
          deger: (_parametreler[ad] as num).toDouble(),
          min: 3,
          max: 40,
          tamSayi: true,
          degisti: (v) => setState(() => _parametreler[ad] = v.round()),
        );
    }
  }
}

class _MetinAlani extends StatelessWidget {
  final String etiket, ipucu, deger;
  final ValueChanged<String> degisti;
  const _MetinAlani({required this.etiket, required this.ipucu, required this.deger, required this.degisti});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Bosluk.m),
        child: TextFormField(
          initialValue: deger,
          decoration: InputDecoration(labelText: etiket, hintText: ipucu),
          onChanged: (v) => degisti(v.trim()),
        ),
      );
}

class _Kaydirici extends StatelessWidget {
  final String etiket;
  final double deger, min, max;
  final bool tamSayi;
  final ValueChanged<double> degisti;
  const _Kaydirici({required this.etiket, required this.deger, required this.min, required this.max, required this.degisti, this.tamSayi = false});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(flex: 2, child: Text(etiket)),
        Expanded(
          flex: 3,
          child: Slider(
            value: deger.clamp(min, max),
            min: min,
            max: max,
            divisions: tamSayi ? (max - min).round() : ((max - min) * 2).round(),
            label: tamSayi ? '${deger.round()}' : deger.toStringAsFixed(1),
            onChanged: degisti,
          ),
        ),
        SizedBox(width: 32, child: Text(tamSayi ? '${deger.round()}' : deger.toStringAsFixed(1), textAlign: TextAlign.end)),
      ]);
}
