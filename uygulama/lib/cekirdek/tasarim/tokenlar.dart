import 'package:material_ui/material_ui.dart';

/// Marka renkleri. Ekranlar bunları doğrudan değil, Theme.of(context).colorScheme üzerinden kullanır.
abstract final class Renkler {
  static const birincil = Color(0xFF5148CC);
  static const vurgu = Color(0xFF0D9488);
  static const acikZemin = Color(0xFFF5F7FC);
  static const yuzey = Color(0xFFFFFFFF);
  static const koyuZemin = Color(0xFF0C1220);
  static const amoledZemin = Color(0xFF000000);
}

/// 4'ün katları.
abstract final class Bosluk {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

abstract final class Yaricap {
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const bento = 24.0;
  static const xxl = 28.0;
}

/// Hareket süreleri. Sistem "animasyonları kapat" diyorsa [Sure.ayarla] sıfır döndürür.
abstract final class Sure {
  static const kisa = Duration(milliseconds: 150);
  static const orta = Duration(milliseconds: 250);
  static const uzun = Duration(milliseconds: 400);

  static Duration ayarla(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;
}
