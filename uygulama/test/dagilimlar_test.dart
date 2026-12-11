import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/ayarlar.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/dagilimlar/dagilimlar_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> ac(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Ayarlar.ornek.yukle();
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const DagilimlarEkrani()));
    await t.pumpAndSettle();
  }

  Finder alan(String etiket) => find.widgetWithText(TextField, etiket);

  testWidgets('varsayılan: standart normalde P(X ≤ 1,96) ve taralı grafik', (t) async {
    await ac(t);
    expect(find.text('P(X ≤ 1.96)'), findsOneWidget);
    expect(find.text('0.975'), findsOneWidget); // 4 basamakta 0.9750
    expect(find.byType(LineChart), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('t dağılımında iki yönlü kritik değer; binomda çubuk grafik ve kantil', (t) async {
    await ac(t);
    await t.tap(find.text('t (Student)'));
    await t.pumpAndSettle();
    await t.tap(find.text('P(X ≤ x)'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kritik değer').last);
    await t.pumpAndSettle();
    // t(10), α = 0,05, iki yönlü: ±2,2281
    expect(find.text('-2.2281  ve  2.2281'), findsOneWidget);

    await t.tap(find.text('Binom'));
    await t.pumpAndSettle();
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.text('Sol kuyruk'), findsNothing); // kesiklide kuyruk seçimi yok
    // Binom(10; 0,5): P(X ≤ x) ≥ 0,05 olan en küçük x = 2
    expect(find.byWidgetPredicate((w) => w is SelectableText && w.data == '2'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('geçersiz parametre hata mesajı gösterir, grafik çizilmez', (t) async {
    await ac(t);
    await t.enterText(alan('Standart sapma (σ)'), '0');
    await t.pumpAndSettle();
    expect(find.text('Standart sapma 0\'dan büyük olmalı'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);

    await t.enterText(alan('Standart sapma (σ)'), '2,5');
    await t.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);
  });
}
