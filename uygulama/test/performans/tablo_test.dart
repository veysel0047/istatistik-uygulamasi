import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:istatistik_app/moduller/veri/tablo_gorunumu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 100 000 satırda Veri ekranı ve tablo görünümü takılmadan açılır, sayfalar arasında gezilir.
void main() {
  const n = 100000;
  final r = math.Random(7);
  final veri = <String, List<dynamic>>{
    'x': [for (var i = 0; i < n; i++) (r.nextDouble() * 100).roundToDouble()],
    'y': [for (var i = 0; i < n; i++) r.nextInt(50)],
    'grup': [for (var i = 0; i < n; i++) 'G${i % 4}'],
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VeriDeposu.klasor = () async => null;
    VeriDeposu.ornek.uygula(veri);
  });

  Future<Duration> sure(Future<void> Function() is_) async {
    final s = Stopwatch()..start();
    await is_();
    return s.elapsed;
  }

  testWidgets('100 000 satır: Veri sekmesi açılır', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    Kabuk.sekme.value = Sekme.veri.index;
    final d = await sure(() async {
      await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const Kabuk()));
      await t.pump(const Duration(milliseconds: 500));
    });
    expect(find.text('x'), findsWidgets);
    expect(d, lessThan(const Duration(seconds: 3)));
  });

  testWidgets('100 000 satır: tablo sayfalı çizilir, sayfa değişimi hızlı', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final ilk = await sure(() async {
      await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const Scaffold(body: TabloGorunumu())));
      await t.pump();
    });
    // Sayfa düğmeleri 50 satırın altında; liste tembel kurulduğu için oraya kaydırılır.
    await t.scrollUntilVisible(find.byTooltip('Sonraki sayfa'), 600, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byTooltip('Sonraki sayfa'));
    await t.pump();
    expect(find.text('1–${TabloGorunumu.sayfaBoyu} / $n'), findsOneWidget);
    final gecis = await sure(() async {
      await t.tap(find.byTooltip('Sonraki sayfa'));
      await t.pump();
    });
    expect(find.text('51–100 / $n'), findsOneWidget);
    expect(ilk, lessThan(const Duration(seconds: 2)));
    expect(gecis, lessThan(const Duration(milliseconds: 500)));
  });
}
