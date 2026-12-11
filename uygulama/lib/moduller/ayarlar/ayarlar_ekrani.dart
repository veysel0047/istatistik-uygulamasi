import 'package:material_ui/material_ui.dart';

import '../../api.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/tasarim/tema.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../guncelleme.dart';
import '../ana_sayfa/modul_duzenle.dart';

/// Ayarlar sekmesi. Ayrıntılı kişiselleştirme merkezi Aşama 5'te bu ekranın üzerine kurulacak.
class AyarlarEkrani extends StatefulWidget {
  const AyarlarEkrani({super.key});

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
        const BolumBasligi('GÖRÜNÜM'),
        ValueListenableBuilder<TemaSecimi>(
          valueListenable: Tema.secim,
          builder: (context, s, _) => SegmentedButton<TemaSecimi>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: TemaSecimi.sistem, label: Text('Sistem'), icon: Icon(Icons.brightness_auto)),
              ButtonSegment(value: TemaSecimi.acik, label: Text('Açık'), icon: Icon(Icons.light_mode)),
              ButtonSegment(value: TemaSecimi.koyu, label: Text('Koyu'), icon: Icon(Icons.dark_mode)),
              ButtonSegment(value: TemaSecimi.amoled, label: Text('AMOLED'), icon: Icon(Icons.contrast)),
            ],
            selected: {s},
            onSelectionChanged: (y) => Tema.sec(y.first),
          ),
        ),
        const SizedBox(height: Bosluk.s),
        Card(
          child: ListTile(
            leading: const Icon(Icons.dashboard_customize_outlined),
            title: const Text('Ana sayfa modülleri'),
            subtitle: const Text('Sırala, sabitle, gizle'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => moduluDuzenle(context),
          ),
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
    );
  }
}
