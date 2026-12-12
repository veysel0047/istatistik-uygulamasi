import 'package:material_ui/material_ui.dart';

import '../../analiz_ekrani.dart' show analizAcAdla;
import '../../cekirdek/asistan/yontem_secici.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/hesap/analizler.dart' show yerelKatalog;
import '../../cekirdek/icerik/akademi_icerigi.dart';
import '../../cekirdek/kod/kod_uretici.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../akademi/akademi_ekrani.dart';
import '../kod_lab/kod_lab_ekrani.dart';
import '../yontem_detay/yontem_detay.dart';

const asistanRengi = Color(0xFF16A34A);

/// Akıllı İstatistik Asistanı: birkaç soruyla uygun yöntemi önerir. Kurala dayalıdır, veri göndermez.
class AsistanEkrani extends StatefulWidget {
  const AsistanEkrani({super.key});

  @override
  State<AsistanEkrani> createState() => _AsistanEkraniState();
}

class _AsistanEkraniState extends State<AsistanEkrani> {
  /// Sırayla verilen cevaplar: (soru, seçilen seçenek).
  final _gecmis = <(AsistanSorusu, Secenek)>[];

  Map<String, String> get _cevaplar => {for (final (s, c) in _gecmis) s.kimlik: c.deger};

  @override
  Widget build(BuildContext context) {
    final ton = modulTonlari(context, asistanRengi);
    final tt = Theme.of(context).textTheme;
    final adim = sonrakiAdim(_cevaplar);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Akıllı İstatistik Asistanı'),
        actions: [
          if (_gecmis.isNotEmpty)
            TextButton.icon(
              onPressed: () => setState(_gecmis.clear),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Baştan'),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
            if (_gecmis.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Bosluk.l),
                child: Text('Birkaç soruya cevap ver, araştırmana uygun analizi önereyim. '
                    'Öneriler kurallara dayanır ve bu cihazda hesaplanır.'),
              ),
            // Önceki cevaplar: dokununca o sorudan yeniden başlanır.
            for (final (i, (s, c)) in _gecmis.indexed)
              Card(
                color: ton.primaryContainer,
                child: ListTile(
                  dense: true,
                  title: Text(s.soru, style: tt.bodySmall?.copyWith(color: ton.onPrimaryContainer)),
                  subtitle: Text(c.etiket, style: tt.titleSmall?.copyWith(color: ton.onPrimaryContainer)),
                  trailing: Icon(Icons.edit_outlined, size: 18, color: ton.onPrimaryContainer, semanticLabel: 'Değiştir'),
                  onTap: () => setState(() => _gecmis.removeRange(i, _gecmis.length)),
                ),
              ),
            const SizedBox(height: Bosluk.s),
            if (adim.soru case final s?) ...[
              Text(s.soru, style: tt.titleMedium),
              if (s.ipucu != null)
                Padding(padding: const EdgeInsets.only(top: Bosluk.xs), child: Text(s.ipucu!, style: tt.bodySmall)),
              const SizedBox(height: Bosluk.s),
              for (final c in s.secenekler)
                Card(
                  child: ListTile(
                    title: Text(c.etiket),
                    subtitle: c.aciklama == null ? null : Text(c.aciklama!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => setState(() => _gecmis.add((s, c))),
                  ),
                ),
            ],
            if (adim.oneri case final o?) _OneriKarti(o),
          ]),
        ),
      ),
    );
  }
}

class _OneriKarti extends StatelessWidget {
  final Oneri o;
  const _OneriKarti(this.o);

  @override
  Widget build(BuildContext context) {
    final ton = modulTonlari(context, asistanRengi);
    final tt = Theme.of(context).textTheme;
    final tanim = o.analiz == null ? null : yerelKatalog.where((a) => a['ad'] == o.analiz).firstOrNull;
    final sablon = o.kod == null ? null : kodSablonu(o.kod!);
    Widget maddeler(List<String> l) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final m in l)
            Padding(
              padding: const EdgeInsets.only(bottom: Bosluk.xs),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('•  '),
                Expanded(child: Text(m)),
              ]),
            ),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        color: ton.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(Bosluk.l),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ÖNERİ', style: tt.labelMedium?.copyWith(color: ton.onPrimaryContainer)),
            const SizedBox(height: Bosluk.xs),
            Text(o.baslik, style: tt.titleLarge?.copyWith(color: ton.onPrimaryContainer)),
          ]),
        ),
      ),
      const SizedBox(height: Bosluk.m),
      const BolumBasligi('NEDEN'),
      maddeler(o.neden),
      if (o.varsayimlar.isNotEmpty) ...[
        const SizedBox(height: Bosluk.s),
        const BolumBasligi('VARSAYIMLAR'),
        maddeler(o.varsayimlar),
      ],
      if (o.alternatif != null) ...[
        const SizedBox(height: Bosluk.s),
        const BolumBasligi('VARSAYIMLAR SAĞLANMAZSA'),
        Text(o.alternatif!),
      ],
      if (o.not != null) ...[
        const SizedBox(height: Bosluk.m),
        Text(o.not!, style: tt.bodySmall),
      ],
      const SizedBox(height: Bosluk.l),
      Wrap(spacing: Bosluk.s, runSpacing: Bosluk.s, children: [
        if (o.analiz != null)
          FilledButton.icon(
            onPressed: () => analizAcAdla(context, o.analiz!),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Analizi aç'),
          ),
        if (tanim != null)
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => YontemDetay(tanim: tanim))),
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Yöntem sayfası'),
          ),
        if (sablon != null)
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => KodEkrani(sablon))),
            icon: const Icon(Icons.code),
            label: const Text('R / Python kodu'),
          ),
        if (o.ders != null)
          OutlinedButton.icon(
            onPressed: () async {
              final d = (await AkademiIcerigi.dersler()).where((d) => d.kimlik == o.ders).firstOrNull;
              if (d != null && context.mounted) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => DersEkrani(d)));
              }
            },
            icon: const Icon(Icons.school_outlined),
            label: const Text('İlgili ders'),
          ),
      ]),
    ]);
  }
}
