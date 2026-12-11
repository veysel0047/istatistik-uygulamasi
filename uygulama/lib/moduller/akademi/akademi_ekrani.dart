import 'package:material_ui/material_ui.dart';

import '../../cekirdek/ayarlar/tercihler.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/durumlar.dart';
import '../../cekirdek/bilesenler/formul_gorunumu.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/hesap/analizler.dart' show yerelKatalog;
import '../../cekirdek/icerik/akademi_icerigi.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../kutuphane/kutuphane_ekrani.dart';
import '../modul_kaydi.dart';
import '../simulasyon/simulasyon_ekrani.dart';
import '../yontem_detay/yontem_detay.dart';

const akademiRengi = Color(0xFFD97706);

/// Bir bağlantının başlığı, simgesi ve açılışı; hedef bulunamazsa null (içerik testi bunu yakalar).
({String baslik, IconData ikon, void Function(BuildContext) ac})? baglantiCoz(Baglanti b) {
  switch (b.tur) {
    case 'yontem':
      final t = yerelKatalog.where((a) => a['ad'] == b.ad).firstOrNull;
      if (t == null) return null;
      return (
        baslik: t['baslik'] as String,
        ikon: Icons.menu_book_outlined,
        ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => YontemDetay(tanim: t))),
      );
    case 'simulasyon':
      final d = deneyler.where((d) => d.baslik == b.ad).firstOrNull;
      if (d == null) return null;
      return (
        baslik: 'Simülasyon: ${d.baslik}',
        ikon: Icons.casino_outlined,
        ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => d.ekran())),
      );
    case 'modul':
      final m = moduller.where((m) => m.kimlik == b.ad).firstOrNull;
      if (m == null) return null;
      return (baslik: m.ad, ikon: m.ikon, ac: m.ac);
  }
  return null;
}

/// İstatistik Akademisi: sıralı dersler ve ilerleme. "Öğren" sekmesinde de bu ekran gösterilir.
class AkademiEkrani extends StatelessWidget {
  const AkademiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final ton = modulTonlari(context, akademiRengi);
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistik Akademisi')),
      body: FutureBuilder<List<Ders>>(
        future: AkademiIcerigi.dersler(),
        builder: (context, s) {
          if (s.hasError) return HataDurumu(mesaj: 'Dersler yüklenemedi: ${s.error}');
          final dersler = s.data;
          if (dersler == null) return Iskelet.liste(adet: 6);
          return ListenableBuilder(
            listenable: Tercihler.ornek,
            builder: (context, _) {
              final biten = dersler.where((d) => Tercihler.ornek.tamamlananDersler.contains(d.kimlik)).length;
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
                    Card(
                      color: ton.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(Bosluk.l),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('$biten / ${dersler.length} ders tamamlandı',
                              style: tt.titleMedium?.copyWith(color: ton.onPrimaryContainer)),
                          const SizedBox(height: Bosluk.s),
                          LinearProgressIndicator(
                            value: biten / dersler.length,
                            color: ton.primary,
                            backgroundColor: ton.surface,
                            semanticsLabel: 'Ders ilerlemesi',
                          ),
                          const SizedBox(height: Bosluk.s),
                          Text('Dersler temelden ileriye sıralı. Her dersin sonunda kısa sorular ve ilgili yöntem sayfaları var.',
                              style: tt.bodySmall?.copyWith(color: ton.onPrimaryContainer)),
                        ]),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.local_library_outlined, color: modulTonlari(context, kutuphaneRengi).primary),
                        title: const Text('İstatistik Kütüphanesi'),
                        subtitle: const Text('Terimler sözlüğü, yöntem kartları, kaynakça'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KutuphaneEkrani())),
                      ),
                    ),
                    const SizedBox(height: Bosluk.m),
                    const BolumBasligi('DERSLER'),
                    for (final (i, d) in dersler.indexed)
                      Card(
                        child: ListTile(
                          leading: Tercihler.ornek.tamamlananDersler.contains(d.kimlik)
                              ? Icon(Icons.check_circle, color: ton.primary, semanticLabel: 'Tamamlandı')
                              : CircleAvatar(
                                  radius: 14,
                                  backgroundColor: ton.primaryContainer,
                                  child: Text('${i + 1}', style: TextStyle(color: ton.onPrimaryContainer, fontSize: 13)),
                                ),
                          title: Text(d.baslik),
                          subtitle: Text('${d.duzey} · ${d.sure} dk\n${d.ozet}'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DersEkrani(d))),
                        ),
                      ),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class DersEkrani extends StatelessWidget {
  final Ders ders;
  const DersEkrani(this.ders, {super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final ilgili = [for (final b in ders.ilgili) ?baglantiCoz(b)];
    return Scaffold(
      appBar: AppBar(title: Text(ders.baslik)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
            Text('${ders.duzey} · ${ders.sure} dk', style: tt.labelMedium),
            const SizedBox(height: Bosluk.xs),
            Text(ders.ozet, style: tt.titleMedium),
            for (final b in ders.bolumler) ...[
              const SizedBox(height: Bosluk.l),
              Text(b.baslik, style: tt.titleSmall),
              const SizedBox(height: Bosluk.xs),
              Text(b.metin),
              if (b.tex case final t?) FormulGorunumu(t),
            ],
            const SizedBox(height: Bosluk.xl),
            const BolumBasligi('KENDİNİ SINA'),
            for (final (i, s) in ders.sorular.indexed) _SoruKarti(s, sira: i + 1),
            if (ilgili.isNotEmpty) ...[
              const SizedBox(height: Bosluk.m),
              const BolumBasligi('İLGİLİ'),
              Wrap(spacing: Bosluk.s, runSpacing: Bosluk.s, children: [
                for (final b in ilgili) ActionChip(avatar: Icon(b.ikon, size: 18), label: Text(b.baslik), onPressed: () => b.ac(context)),
              ]),
            ],
            const SizedBox(height: Bosluk.xl),
            ListenableBuilder(
              listenable: Tercihler.ornek,
              builder: (context, _) => Tercihler.ornek.tamamlananDersler.contains(ders.kimlik)
                  ? FilledButton.tonalIcon(
                      onPressed: () => Tercihler.ornek.dersDegistir(ders.kimlik),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Tamamlandı (geri almak için dokun)'),
                    )
                  : FilledButton.icon(
                      onPressed: () => Tercihler.ornek.dersDegistir(ders.kimlik),
                      icon: const Icon(Icons.done),
                      label: const Text('Dersi tamamladım'),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Çoktan seçmeli soru: seçimden sonra doğru cevap ve açıklama gösterilir; "Yeniden dene" sıfırlar.
class _SoruKarti extends StatefulWidget {
  final Soru soru;
  final int sira;
  const _SoruKarti(this.soru, {required this.sira});

  @override
  State<_SoruKarti> createState() => _SoruKartiState();
}

class _SoruKartiState extends State<_SoruKarti> {
  int? _secilen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final s = widget.soru;
    final secilen = _secilen;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Bosluk.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Bosluk.l),
            child: Text('${widget.sira}. ${s.soru}', style: tt.titleSmall),
          ),
          const SizedBox(height: Bosluk.xs),
          for (final (i, secenek) in s.secenekler.indexed)
            ListTile(
              dense: true,
              leading: Icon(
                secilen == null
                    ? Icons.radio_button_unchecked
                    : i == s.dogru
                        ? Icons.check_circle
                        : i == secilen
                            ? Icons.cancel
                            : Icons.radio_button_unchecked,
                color: secilen == null
                    ? null
                    : i == s.dogru
                        ? cs.primary
                        : i == secilen
                            ? cs.error
                            : cs.outlineVariant,
              ),
              title: Text(secenek),
              onTap: secilen == null ? () => setState(() => _secilen = i) : null,
            ),
          if (secilen != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Bosluk.l, Bosluk.xs, Bosluk.l, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(secilen == s.dogru ? 'Doğru!' : 'Yanlış. Doğru cevap: ${s.secenekler[s.dogru]}',
                    style: tt.labelLarge?.copyWith(color: secilen == s.dogru ? cs.primary : cs.error)),
                const SizedBox(height: Bosluk.xs),
                Text(s.aciklama),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: () => setState(() => _secilen = null), child: const Text('Yeniden dene')),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}
