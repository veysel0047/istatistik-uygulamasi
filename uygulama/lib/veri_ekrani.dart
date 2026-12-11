import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'analiz_ekrani.dart';
import 'api.dart';
import 'cekirdek/bilesenler/durumlar.dart';
import 'cekirdek/tasarim/tema.dart';
import 'elle_giris_ekrani.dart';
import 'guncelleme.dart';

/// Ana ekran: verileri elle gir veya dosyadan yükle.
class VeriEkrani extends StatefulWidget {
  const VeriEkrani({super.key});

  @override
  State<VeriEkrani> createState() => _VeriEkraniState();
}

class _VeriEkraniState extends State<VeriEkrani> {
  final Map<String, List<dynamic>> veri = {};
  bool yukleniyor = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => Guncelleme.kontrolEt(context));
  }

  void _mesaj(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _elleGir([String? mevcutAd]) async {
    final sonuc = await Navigator.push<(String, List<dynamic>)>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ElleGirisEkrani(
          ad: mevcutAd,
          degerler: mevcutAd == null ? null : veri[mevcutAd],
          mevcutAdlar: veri.keys.toSet(),
        ),
      ),
    );
    if (sonuc == null) return;
    final (ad, degerler) = sonuc;
    setState(() {
      if (mevcutAd != null && mevcutAd != ad) veri.remove(mevcutAd);
      veri[ad] = degerler;
    });
  }

  Future<void> _dosyaSec() async {
    final dosya = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt', 'xlsx', 'xls'],
    );
    if (dosya == null) return;
    setState(() => yukleniyor = true);
    try {
      final yeni = await Api.dosyaYukle(dosya.name, await dosya.readAsBytes());
      setState(() => veri.addAll(yeni));
      _mesaj('${yeni.length} sütun yüklendi');
    } catch (e) {
      _mesaj(e.toString());
    } finally {
      if (mounted) setState(() => yukleniyor = false);
    }
  }

  Future<void> _ayarlar() async {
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
    if (tamam == true) await Api.kaydet(k.text);
  }

  @override
  Widget build(BuildContext context) {
    final sutunlar = veri.keys.toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verilerim'),
        actions: [
          if (veri.isNotEmpty)
            IconButton(
                tooltip: 'Tümünü sil', icon: const Icon(Icons.delete_sweep), onPressed: () => setState(veri.clear)),
          const TemaDugmesi(),
          IconButton(tooltip: 'Sunucu ayarı', icon: const Icon(Icons.settings), onPressed: _ayarlar),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => _elleGir(), icon: const Icon(Icons.edit), label: const Text('Elle gir'))),
            const SizedBox(width: 12),
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: yukleniyor ? null : _dosyaSec,
                    icon: yukleniyor
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.upload_file),
                    label: const Text('CSV / Excel'))),
          ]),
        ),
        Expanded(
          child: veri.isEmpty
              ? const BosDurum(
                  ikon: Icons.table_chart_outlined,
                  baslik: 'Henüz veri yok',
                  aciklama: 'Elle bir sütun ekle ya da CSV/Excel dosyası yükle.',
                )
              : ListView.separated(
                  itemCount: sutunlar.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final ad = sutunlar[i];
                    final d = veri[ad]!;
                    final sayisal = d.whereType<num>().length;
                    return ListTile(
                      title: Text(ad),
                      subtitle: Text(
                        '${d.length} değer${sayisal == d.where((e) => e != null).length ? ' · sayısal' : ' · metin/kategori'}\n'
                        '${d.take(8).map((e) => e ?? '–').join(', ')}${d.length > 8 ? ' …' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      onTap: () => _elleGir(ad),
                      trailing: IconButton(
                          icon: const Icon(Icons.close), onPressed: () => setState(() => veri.remove(ad))),
                    );
                  },
                ),
        ),
      ]),
      floatingActionButton: veri.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => AnalizListesi(veri: veri))),
              icon: const Icon(Icons.analytics),
              label: const Text('Analiz yap'),
            ),
    );
  }
}
