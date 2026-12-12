import 'package:material_ui/material_ui.dart';

import '../tasarim/tokenlar.dart';

/// Bölüm üstündeki küçük etiket; sağda isteğe bağlı bir düğme.
/// Metni büyük harfle ver: Dart'ın toUpperCase'i Türkçe i/İ'yi bilmez.
class BolumBasligi extends StatelessWidget {
  final String baslik;
  final Widget? sag;
  const BolumBasligi(this.baslik, {super.key, this.sag});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: Bosluk.xs, bottom: Bosluk.s),
      // Wrap: büyük yazıda sağdaki düğme sığmazsa alt satıra iner, taşmaz.
      child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Semantics(
            header: true,
            child: Text(
              baslik,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: cs.primary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
        ),
        ?sag,
      ]),
    );
  }
}
