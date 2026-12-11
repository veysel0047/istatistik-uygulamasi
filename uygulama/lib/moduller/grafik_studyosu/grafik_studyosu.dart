import 'package:material_ui/material_ui.dart';

import '../../analiz_ekrani.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/hesap/analizler.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../kabuk.dart';
import 'grafik_editoru.dart';

const grafikRengi = Color(0xFFC026D3);

/// Katalogdaki "Grafikler" kategorisi; yeni grafik eklenince burada kendiliğinden görünür.
List<Map<String, dynamic>> get grafikler => [
      for (final a in yerelKatalog)
        if (a['kategori'] == 'Grafikler') a,
    ];

/// Grafik Stüdyosu: her grafik kartı canlı önizlemeli düzenleyiciyi açar (görünüm, yakınlaştırma, PNG).
class GrafikStudyosu extends StatelessWidget {
  const GrafikStudyosu({super.key});

  @override
  Widget build(BuildContext context) {
    final liste = grafikler;
    return Scaffold(
      appBar: AppBar(title: const Text('Grafik Stüdyosu')),
      body: ListenableBuilder(
        listenable: VeriDeposu.ornek,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
          if (VeriDeposu.ornek.bos) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Grafik çizmek için önce veri ekle'),
                trailing: FilledButton.tonal(
                  onPressed: () {
                    Kabuk.sekme.value = Sekme.veri.index;
                    Navigator.popUntil(context, (r) => r.isFirst);
                  },
                  child: const Text('Veri ekle'),
                ),
              ),
            ),
            const SizedBox(height: Bosluk.xl),
          ],
          const BolumBasligi('GRAFİKLER'),
          BentoIzgara(
            genisMi: (_) => true,
            kartlar: [
              for (final g in liste)
                ModulKarti(
                  baslik: g['baslik'] as String,
                  aciklama: g['aciklama'] as String,
                  ikon: analizIkonu(g['ad'] as String),
                  renk: grafikRengi,
                  genis: true,
                  // Veri yoksa analizAc "önce veri ekle" uyarısını gösterir.
                  onTap: () => VeriDeposu.ornek.bos
                      ? analizAc(context, g)
                      : Navigator.push(context, MaterialPageRoute(builder: (_) => GrafikEditoru(tanim: g))),
                ),
            ],
          ),
        ]),
      ),
    );
  }
}
