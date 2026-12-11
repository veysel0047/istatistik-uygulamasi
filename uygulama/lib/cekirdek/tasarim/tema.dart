import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tokenlar.dart';

/// Sıra, eski kayıtlarla uyumlu: 0 sistem, 1 açık, 2 koyu (ThemeMode ile aynı), 3 AMOLED.
enum TemaSecimi { sistem, acik, koyu, amoled }

/// Kullanıcının tema seçimi; telefonda saklanır.
class Tema {
  static final secim = ValueNotifier<TemaSecimi>(TemaSecimi.sistem);

  static Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    final i = p.getInt('tema') ?? 0;
    secim.value = TemaSecimi.values[i.clamp(0, TemaSecimi.values.length - 1)];
  }

  /// Sistem → koyu → AMOLED → açık → sistem
  static Future<void> degistir() async {
    const sira = [TemaSecimi.sistem, TemaSecimi.koyu, TemaSecimi.amoled, TemaSecimi.acik];
    secim.value = sira[(sira.indexOf(secim.value) + 1) % sira.length];
    final p = await SharedPreferences.getInstance();
    await p.setInt('tema', secim.value.index);
  }

  static ThemeMode mod(TemaSecimi s) => switch (s) {
    TemaSecimi.sistem => ThemeMode.system,
    TemaSecimi.acik => ThemeMode.light,
    TemaSecimi.koyu || TemaSecimi.amoled => ThemeMode.dark,
  };

  static final acik = _kur(Brightness.light);
  static final koyu = _kur(Brightness.dark);
  static final amoled = _kur(Brightness.dark, amoled: true);

  static ThemeData _kur(Brightness parlaklik, {bool amoled = false}) {
    final acikMi = parlaklik == Brightness.light;
    final vurgu = ColorScheme.fromSeed(seedColor: Renkler.vurgu, brightness: parlaklik);
    var cs = ColorScheme.fromSeed(seedColor: Renkler.birincil, brightness: parlaklik).copyWith(
      tertiary: acikMi ? Renkler.vurgu : vurgu.primary,
      onTertiary: vurgu.onPrimary,
      tertiaryContainer: vurgu.primaryContainer,
      onTertiaryContainer: vurgu.onPrimaryContainer,
    );
    if (acikMi) {
      // Koyu zeminde #5148CC okunmaz (kontrast < 3:1); orada tohumdan gelen açık ton kalır.
      cs = cs.copyWith(
        primary: Renkler.birincil,
        surface: Renkler.acikZemin,
        surfaceContainerLowest: Renkler.yuzey,
        surfaceContainerLow: const Color(0xFFFBFCFE),
        surfaceContainer: const Color(0xFFEEF1F8),
        surfaceContainerHigh: const Color(0xFFE7EBF4),
        surfaceContainerHighest: const Color(0xFFE0E5F0),
      );
    } else if (amoled) {
      cs = cs.copyWith(
        surface: Renkler.amoledZemin,
        surfaceContainerLowest: Renkler.amoledZemin,
        surfaceContainerLow: const Color(0xFF0A0A10),
        surfaceContainer: const Color(0xFF111119),
        surfaceContainerHigh: const Color(0xFF181822),
        surfaceContainerHighest: const Color(0xFF20202B),
      );
    } else {
      cs = cs.copyWith(
        surface: Renkler.koyuZemin,
        surfaceContainerLowest: const Color(0xFF080D18),
        surfaceContainerLow: const Color(0xFF111827),
        surfaceContainer: const Color(0xFF161F31),
        surfaceContainerHigh: const Color(0xFF1C263B),
        surfaceContainerHighest: const Color(0xFF232E46),
      );
    }

    final kartRengi = acikMi ? cs.surfaceContainerLowest : cs.surfaceContainerLow;
    final temel = ThemeData(colorScheme: cs, useMaterial3: true, fontFamily: 'Inter');
    final tt = temel.textTheme;
    RoundedRectangleBorder kose(double r) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    OutlineInputBorder kenar(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(Yaricap.l), borderSide: BorderSide(color: c, width: w));
    const buton = Size(64, 48);

    return temel.copyWith(
      scaffoldBackgroundColor: cs.surface,
      textTheme: tt.copyWith(
        headlineLarge: tt.headlineLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.8),
        headlineMedium: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.6),
        headlineSmall: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
        titleLarge: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleMedium: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        titleSmall: tt.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        labelLarge: tt.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3, color: cs.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: kartRengi,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: Bosluk.xs + 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Yaricap.xl),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: acikMi ? .6 : .35)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(horizontal: Bosluk.l, vertical: Bosluk.l),
        border: kenar(Colors.transparent),
        enabledBorder: kenar(Colors.transparent),
        focusedBorder: kenar(cs.primary, 2),
        errorBorder: kenar(cs.error),
        focusedErrorBorder: kenar(cs.error, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buton, shape: kose(Yaricap.l), textStyle: tt.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: buton, shape: kose(Yaricap.l), side: BorderSide(color: cs.outlineVariant), textStyle: tt.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: kose(Yaricap.m))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        highlightElevation: 4,
        shape: kose(Yaricap.xl),
        extendedTextStyle: tt.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      chipTheme: ChipThemeData(shape: kose(Yaricap.m), side: BorderSide(color: cs.outlineVariant)),
      segmentedButtonTheme: SegmentedButtonThemeData(style: SegmentedButton.styleFrom(shape: kose(Yaricap.m))),
      listTileTheme: ListTileThemeData(shape: kose(Yaricap.l)),
      dividerTheme: DividerThemeData(color: cs.outlineVariant.withValues(alpha: .5), space: 1),
      dialogTheme: DialogThemeData(backgroundColor: cs.surfaceContainerHigh, shape: kose(Yaricap.xxl)),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: kose(Yaricap.m)),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
}

class TemaDugmesi extends StatelessWidget {
  const TemaDugmesi({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TemaSecimi>(
    valueListenable: Tema.secim,
    builder: (_, s, _) => IconButton(
      tooltip: switch (s) {
        TemaSecimi.sistem => 'Sistem teması',
        TemaSecimi.acik => 'Açık tema',
        TemaSecimi.koyu => 'Koyu tema',
        TemaSecimi.amoled => 'AMOLED tema',
      },
      icon: Icon(switch (s) {
        TemaSecimi.sistem => Icons.brightness_auto,
        TemaSecimi.acik => Icons.light_mode,
        TemaSecimi.koyu => Icons.dark_mode,
        TemaSecimi.amoled => Icons.contrast,
      }),
      onPressed: Tema.degistir,
    ),
  );
}
