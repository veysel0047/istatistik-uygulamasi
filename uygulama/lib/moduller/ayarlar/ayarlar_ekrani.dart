import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../api.dart';
import '../../cekirdek/ayarlar/ayarlar.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/depolama/yedek.dart';
import '../../cekirdek/hesap/analizler.dart';
import '../../cekirdek/tasarim/tema.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../guncelleme.dart';
import '../ana_sayfa/modul_duzenle.dart';

/// Ayarlar sekmesi: görünüm, analiz varsayılanları, yedek, bağlantı.
class AyarlarEkrani extends StatefulWidget {
  const AyarlarEkrani({super.key});

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  Ayarlar get _a => Ayarlar.ornek;

  Future<void> _sunucuAdresi(BuildContext context) async {
    final k = TextEditingController(text: Api.adres);
    final tamam = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sunucu adresi'),
        content: TextField(
          controller: k,
          decoration: const InputDecoration(
              helperText: 'Emülatör: http://10.0.2.2:8000\nTelefon: http://<bilgisayar IP>:8000', helperMaxLines: 3),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (tamam == true) {
      await Api.kaydet(k.text);
      if (mounted) setState(() {});
    }
    k.dispose();
  }

  /// Seçenekleri bir pencerede listeler; seçileni döner.
  Future<void> _sec<T>(String baslik, List<(T, String)> secenekler, T secili, void Function(T) uygula) async {
    final sonuc = await showDialog<T>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(baslik),
        children: [
          for (final (deger, ad) in secenekler)
            ListTile(
              title: Text(ad),
              trailing: deger == secili ? Icon(Icons.check, color: Theme.of(c).colorScheme.primary) : null,
              selected: deger == secili,
              onTap: () => Navigator.pop(c, deger),
            ),
        ],
      ),
    );
    if (sonuc != null) await _a.guncelle((_) => uygula(sonuc));
  }

  Widget _secimSatiri<T>(IconData ikon, String baslik, List<(T, String)> secenekler, T secili, void Function(T) uygula,
          {String? aciklama}) =>
      ListTile(
        leading: Icon(ikon),
        title: Text(baslik),
        subtitle: Text([secenekler.firstWhere((s) => s.$1 == secili, orElse: () => secenekler.first).$2, ?aciklama].join('\n')),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _sec(baslik, secenekler, secili, uygula),
      );

  Future<void> _yedekle() async {
    final mesajci = ScaffoldMessenger.of(context);
    final metin = await yedekOlustur();
    final g = DateTime.now();
    final ad = 'istatistik-yedek-${g.year}${g.month.toString().padLeft(2, '0')}${g.day.toString().padLeft(2, '0')}.json';
    try {
      final yer = await FilePicker.saveFile(
          fileName: ad, bytes: Uint8List.fromList(utf8.encode(metin)), mimeType: 'application/json');
      if (yer != null) mesajci.showSnackBar(const SnackBar(content: Text('Yedek kaydedildi')));
    } catch (e) {
      mesajci.showSnackBar(SnackBar(content: Text('Yedek kaydedilemedi: $e')));
    }
  }

  Future<void> _geriYukle() async {
    final mesajci = ScaffoldMessenger.of(context);
    final dosya = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (dosya == null || !mounted) return;
    final onay = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.restore),
        title: const Text('Yedek geri yüklensin mi?'),
        content: Text('Bu cihazdaki veriler, ayarlar ve favoriler "${dosya.name}" içindekilerle değiştirilecek. '
            'Bu işlem geri alınamaz; önce mevcut durumu yedeklemek isteyebilirsin.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Geri yükle')),
        ],
      ),
    );
    if (onay != true) return;
    try {
      await yedektenYukle(utf8.decode(await dosya.readAsBytes(), allowMalformed: true));
      mesajci.showSnackBar(const SnackBar(content: Text('Yedek geri yüklendi')));
      if (mounted) setState(() {});
    } catch (e) {
      mesajci.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListenableBuilder(
        listenable: _a,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
          const BolumBasligi('GÖRÜNÜM'),
          ValueListenableBuilder<TemaSecimi>(
            valueListenable: Tema.secim,
            builder: (context, s, _) => SegmentedButton<TemaSecimi>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: TemaSecimi.sistem, label: Text('Sistem')),
                ButtonSegment(value: TemaSecimi.acik, label: Text('Açık')),
                ButtonSegment(value: TemaSecimi.koyu, label: Text('Koyu')),
                ButtonSegment(value: TemaSecimi.amoled, label: Text('AMOLED')),
              ],
              selected: {s},
              onSelectionChanged: (y) => Tema.sec(y.first),
            ),
          ),
          const SizedBox(height: Bosluk.s),
          Card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.m, Bosluk.l, Bosluk.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Vurgu rengi', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: Bosluk.s),
                  Wrap(spacing: Bosluk.m, runSpacing: Bosluk.s, children: [
                    for (final (ad, renk) in vurguRenkleri)
                      Semantics(
                        button: true,
                        selected: _a.vurgu == renk,
                        label: '$ad vurgu rengi',
                        child: InkResponse(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _a.guncelle((a) => a.vurgu = renk);
                          },
                          radius: 26,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: renk,
                              shape: BoxShape.circle,
                              border: Border.all(color: _a.vurgu == renk ? cs.onSurface : Colors.transparent, width: 3),
                            ),
                            child: _a.vurgu == renk ? const Icon(Icons.check, color: Colors.white) : null,
                          ),
                        ),
                      ),
                  ]),
                ]),
              ),
              _secimSatiri(Icons.format_size, 'Yazı boyutu', [
                (0.85, 'Küçük'),
                (1.0, 'Normal'),
                (1.15, 'Büyük'),
                (1.3, 'Çok büyük'),
              ], _a.yaziOlcegi, (v) => _a.yaziOlcegi = v, aciklama: 'Telefonun yazı boyutunun üzerine uygulanır'),
              SwitchListTile(
                secondary: const Icon(Icons.motion_photos_off_outlined),
                title: const Text('Animasyonları azalt'),
                subtitle: const Text('Sayfa geçişleri ve yükleme efektleri kapanır'),
                value: _a.animasyonAzalt,
                onChanged: (v) => _a.guncelle((a) => a.animasyonAzalt = v),
              ),
              _secimSatiri(Icons.view_agenda_outlined, 'Ana sayfa modül görünümü', [
                (ModulGorunumu.kart, 'Kartlar'),
                (ModulGorunumu.liste, 'Liste'),
              ], _a.modulGorunumu, (v) => _a.modulGorunumu = v),
              ListTile(
                leading: const Icon(Icons.dashboard_customize_outlined),
                title: const Text('Ana sayfa modülleri'),
                subtitle: const Text('Sırala, sabitle, gizle'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => moduluDuzenle(context),
              ),
            ]),
          ),
          const SizedBox(height: Bosluk.xl),
          const BolumBasligi('ANALİZ'),
          Card(
            child: Column(children: [
              _secimSatiri(Icons.school_outlined, 'Kullanıcı modu', [
                for (final m in KullaniciModu.values) (m, m.ad),
              ], _a.mod, (v) => _a.mod = v, aciklama: 'Yöntem sayfalarında gösterilen ayrıntı düzeyi'),
              _secimSatiri(Icons.rule, 'Anlamlılık düzeyi (α)', [
                for (final a in alfaSecenekleri) (a, 'α = $a · güven düzeyi %${((1 - a) * 100).round()}'),
              ], _a.alfa, (v) => _a.alfa = v, aciklama: 'Hipotez testlerinde varsayılan; formda değiştirilebilir'),
              _secimSatiri(Icons.pin_outlined, 'Ondalık basamak', [
                for (final n in [2, 3, 4, 5, 6]) (n, '$n basamak'),
              ], _a.ondalik, (v) => _a.ondalik = v, aciklama: 'Sonuç ekranındaki sayılar'),
            ]),
          ),
          const SizedBox(height: Bosluk.xl),
          const BolumBasligi('GRAFİK'),
          Card(
            child: Column(children: [
              _secimSatiri(Icons.bar_chart, 'Histogram aralık sayısı', [
                for (final n in [5, 8, 10, 15, 20, 30]) (n, '$n aralık'),
              ], _a.histogramKutu, (v) => _a.histogramKutu = v, aciklama: 'Formdaki varsayılan değer'),
              SwitchListTile(
                secondary: const Icon(Icons.show_chart),
                title: const Text('Saçılımda regresyon doğrusu'),
                value: _a.regresyonCizgisi,
                onChanged: (v) => _a.guncelle((a) => a.regresyonCizgisi = v),
              ),
            ]),
          ),
          const SizedBox(height: Bosluk.xl),
          const BolumBasligi('YEDEK'),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.save_alt),
                title: const Text('Yedekle'),
                subtitle: const Text('Veriler, ayarlar ve favoriler tek bir dosyaya kaydedilir'),
                onTap: _yedekle,
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Yedekten geri yükle'),
                onTap: _geriYukle,
              ),
              ListTile(
                leading: const Icon(Icons.settings_backup_restore),
                title: const Text('Ayarları varsayılana döndür'),
                subtitle: const Text('Veri ve favoriler etkilenmez'),
                onTap: () async {
                  final mesajci = ScaffoldMessenger.of(context);
                  await _a.sifirla();
                  mesajci.showSnackBar(const SnackBar(content: Text('Ayarlar varsayılana döndü')));
                },
              ),
            ]),
          ),
          const SizedBox(height: Bosluk.xl),
          const BolumBasligi('BAĞLANTI'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: const Text('Sunucu adresi'),
              subtitle: Text('${Api.adres}\nYalnız Excel dosyası okumak için, sorulduğunda kullanılır.'),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _sunucuAdresi(context),
            ),
          ),
          const SizedBox(height: Bosluk.xl),
          const BolumBasligi('HAKKINDA'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Sürüm'),
              subtitle: Text(Guncelleme.surum.isEmpty ? 'Geliştirme sürümü' : Guncelleme.surum),
            ),
          ),
        ]),
      ),
    );
  }
}
