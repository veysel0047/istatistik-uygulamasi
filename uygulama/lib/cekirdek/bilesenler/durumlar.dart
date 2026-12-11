import 'package:material_ui/material_ui.dart';

import '../tasarim/tokenlar.dart';

/// Boş ekran: ikon, başlık, açıklama ve isteğe bağlı bir eylem.
class BosDurum extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? aciklama;
  final Widget? eylem;
  const BosDurum({super.key, required this.ikon, required this.baslik, this.aciklama, this.eylem});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Bosluk.xxl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: cs.primaryContainer.withValues(alpha: .6), borderRadius: BorderRadius.circular(Yaricap.xxl)),
            child: Icon(ikon, size: 40, color: cs.onPrimaryContainer),
          ),
          const SizedBox(height: Bosluk.l),
          Text(baslik, style: tt.titleMedium, textAlign: TextAlign.center),
          if (aciklama != null) ...[
            const SizedBox(height: Bosluk.s),
            Text(aciklama!, style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant), textAlign: TextAlign.center),
          ],
          if (eylem != null) ...[const SizedBox(height: Bosluk.xl), eylem!],
        ]),
      ),
    );
  }
}

/// Hata ekranı: anlaşılır mesaj ve "Yeniden dene".
class HataDurumu extends StatelessWidget {
  final String mesaj;
  final VoidCallback? yenidenDene;
  const HataDurumu({super.key, required this.mesaj, this.yenidenDene});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Bosluk.xxl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(Yaricap.xxl)),
            child: Icon(Icons.cloud_off_rounded, size: 40, color: cs.onErrorContainer),
          ),
          const SizedBox(height: Bosluk.l),
          Text('Bir sorun oluştu', style: tt.titleMedium),
          const SizedBox(height: Bosluk.s),
          Text(mesaj, style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant), textAlign: TextAlign.center),
          if (yenidenDene != null) ...[
            const SizedBox(height: Bosluk.xl),
            FilledButton.tonalIcon(onPressed: yenidenDene, icon: const Icon(Icons.refresh), label: const Text('Yeniden dene')),
          ],
        ]),
      ),
    );
  }
}

/// Yüklenirken içerik yerine gösterilen, nabız gibi atan gri bloklar.
class Iskelet extends StatefulWidget {
  final double yukseklik;
  final double? genislik;
  final double yaricap;
  const Iskelet({super.key, this.yukseklik = 16, this.genislik, this.yaricap = Yaricap.s});

  /// Liste ekranları için hazır iskelet: [adet] satır kart.
  /// Ekran okuyucu yalnız bir kez "Yükleniyor" der.
  static Widget liste({int adet = 6}) => Semantics(
    container: true,
    label: 'Yükleniyor',
    child: ExcludeSemantics(
      child: ListView.separated(
        padding: const EdgeInsets.all(Bosluk.l),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: adet,
        separatorBuilder: (_, _) => const SizedBox(height: Bosluk.m),
        itemBuilder: (_, _) => const Row(children: [
          Iskelet(yukseklik: 48, genislik: 48, yaricap: Yaricap.m),
          SizedBox(width: Bosluk.l),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Iskelet(yukseklik: 14, genislik: 160),
              SizedBox(height: Bosluk.s),
              Iskelet(yukseklik: 12),
            ]),
          ),
        ]),
      ),
    ),
  );

  @override
  State<Iskelet> createState() => _IskeletState();
}

class _IskeletState extends State<Iskelet> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FadeTransition(
      opacity: Tween(begin: .45, end: 1.0).animate(_c),
      child: Container(
        height: widget.yukseklik,
        width: widget.genislik,
        decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(widget.yaricap)),
      ),
    );
  }
}
