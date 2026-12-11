import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';

import '../tasarim/tokenlar.dart';

/// LaTeX formül; dar ekranda yatay kaydırılır, çözümlenemezse ham metin gösterilir.
class FormulGorunumu extends StatelessWidget {
  final String tex;
  const FormulGorunumu(this.tex, {super.key});

  @override
  Widget build(BuildContext context) {
    // Kalın yazı, formüldeki değişkenleri dik ve kalın gösterir; matematik normal ağırlıkla çizilir.
    final stil = Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w400);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: Bosluk.s),
      child: Math.tex(
        tex,
        textStyle: stil,
        onErrorFallback: (e) => Text(tex, style: stil),
      ),
    );
  }
}
