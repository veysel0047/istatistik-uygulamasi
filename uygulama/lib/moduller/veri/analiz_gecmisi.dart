import 'package:material_ui/material_ui.dart';

import '../../analiz_ekrani.dart' show analizIkonu;
import '../../cekirdek/ayarlar/tercihler.dart';
import '../../cekirdek/bilesenler/durumlar.dart';
import '../../sonuc_ekrani.dart';

String _tarih(DateTime z) {
  String iki(int v) => v.toString().padLeft(2, '0');
  return '${iki(z.day)}.${iki(z.month)}.${z.year} ${iki(z.hour)}:${iki(z.minute)}';
}

/// Çalıştırılan analizlerin sonuçları; veri değişse de sonuç kaydedildiği gibi açılır.
class AnalizGecmisiEkrani extends StatelessWidget {
  const AnalizGecmisiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tercihler.ornek;
    return ListenableBuilder(
      listenable: t,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Analiz geçmişi'), actions: [
          if (t.gecmis.isNotEmpty)
            IconButton(
              tooltip: 'Geçmişi temizle',
              icon: const Icon(Icons.delete_sweep),
              onPressed: () async {
                final evet = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Geçmiş temizlensin mi?'),
                    content: Text('${t.gecmis.length} analiz sonucu silinecek. Verilerin etkilenmez.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Temizle')),
                    ],
                  ),
                );
                if (evet == true) t.gecmisiSil();
              },
            ),
        ]),
        body: t.gecmis.isEmpty
            ? const BosDurum(
                ikon: Icons.history,
                baslik: 'Henüz analiz yok',
                aciklama: 'Çalıştırdığın analizlerin sonuçları burada saklanır (son ${Tercihler.azamiGecmis}).',
              )
            : ListView(children: [
                for (final g in t.gecmis)
                  ListTile(
                    leading: Icon(analizIkonu(g.ad)),
                    title: Text(g.baslik),
                    subtitle: Text(_tarih(g.zaman)),
                    trailing: IconButton(
                      tooltip: 'Sil',
                      icon: const Icon(Icons.close),
                      onPressed: () => t.gecmisiSil(g),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SonucEkrani(baslik: g.baslik, sonuc: g.sonuc)),
                    ),
                  ),
              ]),
      ),
    );
  }
}
