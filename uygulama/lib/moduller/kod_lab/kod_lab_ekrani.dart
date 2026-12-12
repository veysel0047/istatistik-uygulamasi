import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/kod/kod_uretici.dart';
import '../../cekirdek/tasarim/tokenlar.dart';

const kodLabRengi = Color(0xFFE11D48);

/// R ve Python Kod Laboratuvarı: şablon listesi.
class KodLabEkrani extends StatelessWidget {
  const KodLabEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final ton = modulTonlari(context, kodLabRengi);
    final kategoriler = {for (final s in kodSablonlari) s.kategori};
    return Scaffold(
      appBar: AppBar(title: const Text('R ve Python Kod Laboratuvarı')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
            const Text('Bir analiz seç; sütunlarına göre R, Python ve SPSS kodu hazırlanır. '
                'Kod bu cihazda çalıştırılmaz: kopyalayıp kendi bilgisayarında, verinin CSV kopyasıyla çalıştırırsın.'),
            const SizedBox(height: Bosluk.l),
            for (final k in kategoriler) ...[
              BolumBasligi(k.toUpperCase()),
              for (final s in kodSablonlari.where((s) => s.kategori == k))
                Card(
                  child: ListTile(
                    leading: Icon(Icons.code, color: ton.primary),
                    title: Text(s.baslik),
                    subtitle: s.analiz == null ? const Text('Uygulamada yok; yalnız kod') : null,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => KodEkrani(s))),
                  ),
                ),
              const SizedBox(height: Bosluk.m),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Bir şablonun parametreleri, dil seçimi ve üretilen kod.
class KodEkrani extends StatefulWidget {
  final KodSablonu sablon;
  const KodEkrani(this.sablon, {super.key});

  @override
  State<KodEkrani> createState() => _KodEkraniState();
}

class _KodEkraniState extends State<KodEkrani> {
  var _dil = Dil.r;
  final _degerler = <String, Object>{};
  late final List<String> _sutunlar = VeriDeposu.ornek.veri.keys.toList();
  final _metinler = <String, TextEditingController>{};

  bool get _veriVar => _sutunlar.isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Veri yoksa yer tutucu adlar: kod yine üretilir, kullanıcı kendi sütun adlarını yazar.
    var i = 0;
    for (final p in widget.sablon.parametreler) {
      switch (p.tur) {
        case 'sutun':
          _degerler[p.ad] = _veriVar ? _sutunlar[i++ % _sutunlar.length] : 'degisken${++i}';
          if (!_veriVar) _metinler[p.ad] = TextEditingController(text: _degerler[p.ad] as String);
        case 'sutunlar':
          final adlar = _veriVar ? _sutunlar.take(3).toList() : ['grup1', 'grup2', 'grup3'];
          _degerler[p.ad] = adlar;
          if (!_veriVar) _metinler[p.ad] = TextEditingController(text: adlar.join(', '));
        default:
          _degerler[p.ad] = p.varsayilan ?? 0;
          _metinler[p.ad] = TextEditingController(text: '${p.varsayilan ?? 0}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _metinler.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Regresyonda Y, X listesinde olmasın (aynı sütun iki kez model bozar).
  List<String> _secenekler(String ad) =>
      ad == 'xler' ? _sutunlar.where((s) => s != _degerler['y']).toList() : _sutunlar;

  /// Kod üretilemiyorsa nedeni.
  String? get _eksik {
    for (final p in widget.sablon.parametreler) {
      final v = _degerler[p.ad];
      if (p.tur == 'sutun' && (v as String).trim().isEmpty) return '"${p.baslik}" boş olamaz';
      if (p.tur == 'sutunlar') {
        final l = (v as List).where((s) => s != _degerler['y']).toList();
        final enAz = const {'anova', 'kruskal_wallis'}.contains(widget.sablon.kimlik) ? 2 : 1;
        if (l.length < enAz) return '"${p.baslik}" için en az $enAz sütun seç';
      }
    }
    return null;
  }

  Map<String, Object> get _temiz => {
        for (final MapEntry(:key, :value) in _degerler.entries)
          key: key == 'xler' ? (value as List).where((s) => s != _degerler['y']).toList() : value,
      };

  Future<void> _csvKaydet() async {
    final mesajci = ScaffoldMessenger.of(context);
    try {
      final yer = await FilePicker.saveFile(
        fileName: 'veri.csv',
        bytes: utf8.encode(csvYaz(VeriDeposu.ornek.veri)),
        mimeType: 'text/csv',
      );
      if (yer != null) mesajci.showSnackBar(const SnackBar(content: Text('veri.csv kaydedildi')));
    } catch (e) {
      mesajci.showSnackBar(SnackBar(content: Text('CSV kaydedilemedi: $e')));
    }
  }

  Widget _alan(KodParametresi p) {
    switch (p.tur) {
      case 'sutun' when _veriVar:
        return DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _degerler[p.ad] as String,
          decoration: InputDecoration(labelText: p.baslik),
          items: [for (final s in _sutunlar) DropdownMenuItem(value: s, child: Text(s))],
          onChanged: (v) => setState(() => _degerler[p.ad] = v!),
        );
      case 'sutunlar' when _veriVar:
        final secili = _degerler[p.ad] as List<String>;
        return InputDecorator(
          decoration: InputDecoration(labelText: p.baslik),
          child: Wrap(spacing: Bosluk.s, runSpacing: Bosluk.xs, children: [
            for (final s in _secenekler(p.ad))
              FilterChip(
                label: Text(s),
                selected: secili.contains(s),
                onSelected: (v) => setState(() => _degerler[p.ad] = v ? [...secili, s] : [for (final e in secili) if (e != s) e]),
              ),
          ]),
        );
      case 'sayi':
        return TextField(
          controller: _metinler[p.ad],
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          decoration: InputDecoration(labelText: p.baslik),
          onChanged: (v) => setState(() => _degerler[p.ad] = num.tryParse(v.replaceAll(',', '.')) ?? p.varsayilan ?? 0),
        );
      default: // veri yok: sütun adları elle yazılır
        final coklu = p.tur == 'sutunlar';
        return TextField(
          controller: _metinler[p.ad],
          decoration: InputDecoration(labelText: p.baslik, helperText: coklu ? 'Virgülle ayır' : null),
          onChanged: (v) => setState(() => _degerler[p.ad] =
              coklu ? [for (final s in v.split(',')) if (s.trim().isNotEmpty) s.trim()] : v.trim()),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sablon;
    final tt = Theme.of(context).textTheme;
    final eksik = _eksik;
    final kod = eksik == null ? s.uret(_dil, _temiz) : null;
    return Scaffold(
      appBar: AppBar(title: Text(s.baslik)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
            if (!_veriVar)
              Padding(
                padding: const EdgeInsets.only(bottom: Bosluk.m),
                child: Text('Yüklü veri yok: sütun adlarını kendin yaz.', style: tt.bodySmall),
              ),
            for (final p in s.parametreler) Padding(padding: const EdgeInsets.only(bottom: Bosluk.m), child: _alan(p)),
            SegmentedButton<Dil>(
              showSelectedIcon: false,
              segments: [for (final d in Dil.values) ButtonSegment(value: d, label: Text(d.ad))],
              selected: {_dil},
              onSelectionChanged: (v) => setState(() => _dil = v.first),
            ),
            const SizedBox(height: Bosluk.m),
            if (kod == null)
              Text(eksik!, style: tt.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error))
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Bosluk.l),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () async {
                          final mesajci = ScaffoldMessenger.of(context);
                          await Clipboard.setData(ClipboardData(text: kod));
                          mesajci.showSnackBar(SnackBar(content: Text('${_dil.ad} kodu kopyalandı')));
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Kopyala'),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SelectableText(kod, style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5)),
                    ),
                  ]),
                ),
              ),
            const SizedBox(height: Bosluk.m),
            if (_veriVar)
              OutlinedButton.icon(
                onPressed: _csvKaydet,
                icon: const Icon(Icons.download_outlined),
                label: const Text('Veriyi veri.csv olarak kaydet'),
              ),
            const SizedBox(height: Bosluk.s),
            Text(
              switch (_dil) {
                Dil.r => 'R: veri.csv kodla aynı klasörde olmalı (ya da setwd ile klasörü seç).',
                Dil.python => 'Python: pandas ve scipy gerekir${s.statsmodels ? ', ayrıca statsmodels' : ''}'
                    '${s.grafik ? ', grafik için matplotlib' : ''}.',
                Dil.spss => 'SPSS: değişken adları boşluk ve özel karakter içeremez; gerekirse önce yeniden adlandır.',
              },
              style: tt.bodySmall,
            ),
          ]),
        ),
      ),
    );
  }
}
