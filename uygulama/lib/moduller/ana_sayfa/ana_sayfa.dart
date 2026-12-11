import 'package:material_ui/material_ui.dart';

import '../../analiz_ekrani.dart';
import '../../cekirdek/ayarlar/ayarlar.dart';
import '../../cekirdek/ayarlar/tercihler.dart';
import '../../cekirdek/hesap/analizler.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../kabuk.dart';
import '../../veri_ekrani.dart';
import '../modul_kaydi.dart';
import 'modul_duzenle.dart';

/// "5 dk önce" gibi kısa Türkçe zaman.
String gecenSure(DateTime t, [DateTime? simdi]) {
  final f = (simdi ?? DateTime.now()).difference(t);
  if (f.inMinutes < 1) return 'az önce';
  if (f.inHours < 1) return '${f.inMinutes} dk önce';
  if (f.inDays < 1) return '${f.inHours} sa önce';
  if (f.inDays < 7) return '${f.inDays} gün önce';
  String iki(int n) => n.toString().padLeft(2, '0');
  return '${iki(t.day)}.${iki(t.month)}.${t.year}';
}

/// Kontrol merkezi: arama, hızlı erişim, modüller, favoriler, son kullanılanlar.
class AnaSayfa extends StatelessWidget {
  const AnaSayfa({super.key});

  @override
  Widget build(BuildContext context) {
    final tercih = Tercihler.ornek;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([tercih, Ayarlar.ornek]),
          builder: (context, _) {
            final sira = tercih.sirala([for (final m in moduller) m.kimlik]);
            final gorunen = [
              for (final k in sira)
                if (!tercih.gizliModuller.contains(k)) modulBul(k)!,
            ];
            // Sabitlenenler geniş kart olarak en üstte.
            gorunen.sort((a, b) =>
                (tercih.sabitModuller.contains(b.kimlik) ? 1 : 0) - (tercih.sabitModuller.contains(a.kimlik) ? 1 : 0));

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.l, Bosluk.l, Bosluk.xxl),
                  children: [
                    const _Baslik(),
                    const SizedBox(height: Bosluk.l),
                    const _Arama(),
                    const SizedBox(height: Bosluk.xl),
                    const BolumBasligi('HIZLI ERİŞİM'),
                    const _HizliErisim(),
                    const SizedBox(height: Bosluk.xl),
                    BolumBasligi(
                      'MODÜLLER',
                      sag: TextButton.icon(
                        onPressed: () => moduluDuzenle(context),
                        icon: const Icon(Icons.tune, size: 18),
                        label: const Text('Düzenle'),
                      ),
                    ),
                    if (gorunen.isEmpty)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.visibility_off_outlined),
                          title: const Text('Tüm modüller gizli'),
                          subtitle: const Text('Göstermek için Düzenle\'ye dokun.'),
                          onTap: () => moduluDuzenle(context),
                        ),
                      )
                    else if (Ayarlar.ornek.modulGorunumu == ModulGorunumu.liste)
                      for (final m in gorunen)
                        Card(
                          child: ListTile(
                            leading: Icon(m.ikon, color: modulTonlari(context, m.renk).primary),
                            title: Text(m.ad),
                            subtitle: Text(m.aciklama),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => m.ac(context),
                          ),
                        )
                    else
                      BentoIzgara(
                        genisMi: (i) => tercih.sabitModuller.contains(gorunen[i].kimlik),
                        kartlar: [
                          for (final m in gorunen)
                            ModulKarti(
                              baslik: m.ad,
                              aciklama: m.aciklama,
                              ikon: m.ikon,
                              renk: m.renk,
                              genis: tercih.sabitModuller.contains(m.kimlik),
                              onTap: () => m.ac(context),
                            ),
                        ],
                      ),
                    if (tercih.favoriler.isNotEmpty) ...[
                      const SizedBox(height: Bosluk.xl),
                      const BolumBasligi('FAVORİ ARAÇLAR'),
                      Wrap(spacing: Bosluk.s, runSpacing: Bosluk.s, children: [
                        for (final MapEntry(key: ad, value: baslik) in tercih.favoriler.entries)
                          ActionChip(
                            avatar: Icon(analizIkonu(ad), size: 18),
                            label: Text(baslik),
                            onPressed: () => analizAcAdla(context, ad),
                          ),
                      ]),
                    ],
                    if (tercih.sonKullanilanlar.isNotEmpty) ...[
                      const SizedBox(height: Bosluk.xl),
                      const BolumBasligi('SON KULLANILANLAR'),
                      Card(
                        child: Column(children: [
                          for (final s in tercih.sonKullanilanlar.take(5))
                            ListTile(
                              leading: Icon(analizIkonu(s.ad)),
                              title: Text(s.baslik),
                              trailing: Text(gecenSure(s.zaman), style: Theme.of(context).textTheme.labelSmall),
                              onTap: () => analizAcAdla(context, s.ad),
                            ),
                        ]),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Baslik extends StatelessWidget {
  const _Baslik();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(children: [
      ExcludeSemantics(
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Renkler.birincil, Renkler.vurgu],
            ),
            borderRadius: BorderRadius.circular(Yaricap.l),
          ),
          child: const Icon(Icons.query_stats_rounded, color: Colors.white, size: 28),
        ),
      ),
      const SizedBox(width: Bosluk.m),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text('İstatistik', style: tt.headlineSmall)),
          Text('Analiz kontrol merkezi', style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ),
    ]);
  }
}

/// Modülleri ve analizleri arar.
class _Arama extends StatelessWidget {
  const _Arama();

  static String _sade(String s) => sadelestir(s);

  @override
  Widget build(BuildContext context) {
    return SearchAnchor.bar(
      barHintText: 'Analiz veya modül ara',
      barElevation: const WidgetStatePropertyAll(0),
      barBackgroundColor: WidgetStatePropertyAll(Theme.of(context).colorScheme.surfaceContainer),
      suggestionsBuilder: (context, kontrol) {
        final q = _sade(kontrol.text.trim());
        final tercih = Tercihler.ornek;
        final modulSonuc = [
          for (final m in moduller)
            if (!tercih.gizliModuller.contains(m.kimlik) && (q.isEmpty || _sade('${m.ad} ${m.aciklama}').contains(q))) m,
        ];
        final analizSonuc = [
          for (final a in yerelKatalog)
            if (q.isEmpty || _sade('${a['baslik']} ${a['aciklama']}').contains(q)) a,
        ];
        void ac(VoidCallback f) {
          kontrol.closeView(null);
          f();
        }

        return [
          for (final m in modulSonuc)
            ListTile(
              leading: Icon(m.ikon, color: modulTonlari(context, m.renk).primary),
              title: Text(m.ad),
              subtitle: const Text('Modül'),
              onTap: () => ac(() => m.ac(context)),
            ),
          for (final a in analizSonuc)
            ListTile(
              leading: Icon(analizIkonu(a['ad'] as String)),
              title: Text(a['baslik'] as String),
              subtitle: Text(a['aciklama'] as String, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => ac(() => analizAc(context, a)),
            ),
          if (modulSonuc.isEmpty && analizSonuc.isEmpty)
            const ListTile(leading: Icon(Icons.search_off), title: Text('Sonuç yok')),
        ];
      },
    );
  }
}

class _HizliErisim extends StatelessWidget {
  const _HizliErisim();

  @override
  Widget build(BuildContext context) {
    final kisayollar = [
      (Icons.edit_note_rounded, 'Elle gir', () => elleGir(context)),
      (Icons.upload_file_rounded, 'Dosya yükle', () => dosyadanYukle(context)),
      (Icons.play_circle_outline_rounded, 'Analize başla', () => Kabuk.sekme.value = Sekme.analiz.index),
    ];
    return Row(children: [
      for (final (i, (ikon, ad, f)) in kisayollar.indexed) ...[
        if (i > 0) const SizedBox(width: Bosluk.s),
        Expanded(
          child: FilledButton.tonal(
            onPressed: f,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: Bosluk.m, horizontal: Bosluk.xs),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Yaricap.xl)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(ikon),
              const SizedBox(height: Bosluk.xs),
              Text(ad, textAlign: TextAlign.center, maxLines: 2),
            ]),
          ),
        ),
      ],
    ]);
  }
}
