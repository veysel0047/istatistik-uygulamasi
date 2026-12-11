import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'cekirdek/bilesenler/durumlar.dart';
import 'cekirdek/depolama/csv_okuyucu.dart';
import 'cekirdek/depolama/veri_deposu.dart';
import 'elle_giris_ekrani.dart';
import 'kabuk.dart';

VeriDeposu get _depo => VeriDeposu.ornek;

/// Elle giriş sayfasını açar; [mevcutAd] verilirse o sütunu düzenler. Ana sayfa da kullanır.
Future<void> elleGir(BuildContext context, [String? mevcutAd]) async {
  final sonuc = await Navigator.push<(String, List<dynamic>)>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ElleGirisEkrani(
        ad: mevcutAd,
        degerler: mevcutAd == null ? null : _depo.veri[mevcutAd],
        mevcutAdlar: _depo.veri.keys.toSet(),
      ),
    ),
  );
  if (sonuc == null) return;
  final (ad, degerler) = sonuc;
  _depo.sutunYaz(ad, degerler, eskiAd: mevcutAd);
}

/// CSV/Excel seçtirir ve sütunları veri setine ekler. CSV telefonda okunur; Excel'i okumak için
/// dosya, kullanıcı onay verirse sunucuya gönderilir. [yukleniyor] düğmelerin bekleme durumu içindir.
Future<void> dosyadanYukle(BuildContext context, {ValueNotifier<bool>? yukleniyor}) async {
  final mesajci = ScaffoldMessenger.of(context);
  final dosya = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['csv', 'txt', 'xlsx', 'xls'],
  );
  if (dosya == null) return;
  final excel = RegExp(r'\.xlsx?$', caseSensitive: false).hasMatch(dosya.name);
  if (excel) {
    if (!context.mounted) return;
    final izin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.cloud_upload_outlined),
        title: const Text('Excel dosyası sunucuya gönderilsin mi?'),
        content: Text('Excel dosyaları telefonda okunamıyor. "${dosya.name}" okunmak için '
            '${Api.adres} adresine gönderilecek; sunucu dosyayı saklamaz.\n\n'
            'Göndermek istemezsen dosyayı Excel\'de "CSV olarak kaydet" ile kaydedip yükleyebilirsin; '
            'CSV telefonda okunur.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Gönder')),
        ],
      ),
    );
    if (izin != true) return;
  }
  yukleniyor?.value = true;
  try {
    final baytlar = await dosya.readAsBytes();
    final yeni = excel
        ? await Api.dosyaYukle(dosya.name, baytlar)
        : csvOku(utf8.decode(baytlar, allowMalformed: true));
    _depo.ekle(yeni);
    mesajci.showSnackBar(SnackBar(content: Text('${yeni.length} sütun yüklendi')));
  } catch (e) {
    mesajci.showSnackBar(SnackBar(content: Text(e.toString())));
  } finally {
    yukleniyor?.value = false;
  }
}

/// Silme sonrası "Geri al" seçeneği sunar.
void _geriAlinabilir(BuildContext context, String mesaj, Map<String, List<dynamic>> once) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(mesaj),
      action: SnackBarAction(label: 'Geri al', onPressed: () => _depo.geriYukle(once)),
    ));
}
/// Veri sekmesi: sütunları listeler, elle giriş ve dosya yükleme.
class VeriEkrani extends StatefulWidget {
  const VeriEkrani({super.key});

  @override
  State<VeriEkrani> createState() => _VeriEkraniState();
}

class _VeriEkraniState extends State<VeriEkrani> {
  final _yukleniyor = ValueNotifier(false);

  @override
  void dispose() {
    _yukleniyor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _depo,
      builder: (context, _) {
        final veri = _depo.veri;
        final sutunlar = veri.keys.toList();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Verilerim'),
            actions: [
              if (veri.isNotEmpty)
                IconButton(tooltip: 'Tümünü sil', icon: const Icon(Icons.delete_sweep), onPressed: () => _geriAlinabilir(context, 'Tüm veriler silindi', _depo.temizle())),
            ],
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                    child: OutlinedButton.icon(
                        onPressed: () => elleGir(context), icon: const Icon(Icons.edit), label: const Text('Elle gir'))),
                const SizedBox(width: 12),
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _yukleniyor,
                    builder: (context, yukleniyor, _) => OutlinedButton.icon(
                        onPressed: yukleniyor ? null : () => dosyadanYukle(context, yukleniyor: _yukleniyor),
                        icon: yukleniyor
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.upload_file),
                        label: const Text('CSV / Excel')),
                  ),
                ),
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
                          onTap: () => elleGir(context, ad),
                          trailing: IconButton(
                              tooltip: '$ad sütununu sil', icon: const Icon(Icons.close), onPressed: () => _geriAlinabilir(context, '$ad silindi', _depo.sil(ad))),
                        );
                      },
                    ),
            ),
          ]),
          floatingActionButton: veri.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => Kabuk.sekme.value = Sekme.analiz.index,
                  icon: const Icon(Icons.analytics),
                  label: const Text('Analiz yap'),
                ),
        );
      },
    );
  }
}
