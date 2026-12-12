import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tasarim/tokenlar.dart';

/// Bir rengin, içinde bulunulan temaya (açık/koyu) uygun, okunur tonları.
/// Tohum renkten Material 3 tonal paleti kurulur; böylece her modül rengi her temada AA kontrast verir.
ColorScheme modulTonlari(BuildContext context, Color renk) =>
    ColorScheme.fromSeed(seedColor: renk, brightness: Theme.of(context).brightness);

/// Bento ızgarasındaki bir kart. [genis] kart tüm satırı kaplar (sabitlenmiş modüller).
class ModulKarti extends StatelessWidget {
  final String baslik;
  final String aciklama;
  final IconData ikon;
  final Color renk;
  final bool genis;
  final VoidCallback onTap;
  const ModulKarti({
    super.key,
    required this.baslik,
    required this.aciklama,
    required this.ikon,
    required this.renk,
    required this.onTap,
    this.genis = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ton = modulTonlari(context, renk);
    final tt = Theme.of(context).textTheme;
    final rozet = Container(
      width: genis ? 56 : 44,
      height: genis ? 56 : 44,
      decoration: BoxDecoration(color: ton.primaryContainer, borderRadius: BorderRadius.circular(Yaricap.l)),
      child: Icon(ikon, color: ton.onPrimaryContainer, size: genis ? 30 : 24),
    );
    final metin = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(baslik, style: (genis ? tt.titleLarge : tt.titleSmall)?.copyWith(color: cs.onSurface), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: Bosluk.xs),
        Text(aciklama, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
      ],
    );

    void ac() {
      HapticFeedback.selectionClick();
      onTap();
    }

    // excludeSemantics içteki InkWell'in dokunma eylemini de siler; ekran okuyucu için burada verilir.
    return Semantics(
      button: true,
      label: '$baslik. $aciklama',
      onTap: ac,
      excludeSemantics: true,
      child: Material(
        color: Theme.of(context).cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Yaricap.bento),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: .5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: ac,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                // Saydam ucu aynı renkten: Colors.transparent siyaha doğru grileştirir.
                colors: [ton.primaryContainer.withValues(alpha: genis ? .55 : .35), ton.primaryContainer.withValues(alpha: 0)],
              ),
            ),
            padding: const EdgeInsets.all(Bosluk.l),
            child: genis
                ? Row(children: [
                    rozet,
                    const SizedBox(width: Bosluk.l),
                    Expanded(child: metin),
                    Icon(Icons.arrow_forward_rounded, color: ton.primary),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    rozet,
                    const Spacer(),
                    metin,
                  ]),
          ),
        ),
      ),
    );
  }
}

/// Kartları sütunlara yerleştirir: [genisMi] true olan kart tüm satırı kaplar.
/// Sütun sayısı ekran genişliğine göre 2 (telefon), 3 (küçük tablet) veya 4'tür.
class BentoIzgara extends StatelessWidget {
  final List<Widget> kartlar;
  final bool Function(int i) genisMi;
  final double kareYukseklik;
  final double genisYukseklik;
  const BentoIzgara({
    super.key,
    required this.kartlar,
    required this.genisMi,
    this.kareYukseklik = 148,
    this.genisYukseklik = 104,
  });

  static int sutunSayisi(double genislik) => genislik >= 900 ? 4 : genislik >= 560 ? 3 : 2;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        const ara = Bosluk.m;
        final sutun = sutunSayisi(k.maxWidth);
        final kare = (k.maxWidth - ara * (sutun - 1)) / sutun;
        // Büyük yazı boyutunda kartların taşmaması için yükseklik yazıyla büyür.
        final olcek = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
        return Wrap(spacing: ara, runSpacing: ara, children: [
          for (var i = 0; i < kartlar.length; i++)
            SizedBox(
              width: genisMi(i) ? k.maxWidth : kare,
              height: (genisMi(i) ? genisYukseklik : kareYukseklik) * olcek,
              child: kartlar[i],
            ),
        ]);
      });
}
