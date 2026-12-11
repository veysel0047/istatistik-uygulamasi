import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/ayarlar.dart';
import 'package:istatistik_app/cekirdek/hesap/simulasyon.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/simulasyon/simulasyon_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> ac(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400); // 360 dp genişlik
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Ayarlar.ornek.yukle();
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const SimulasyonLab()));
    await t.pumpAndSettle();
  }

  Future<void> gor(WidgetTester t, Finder f) => t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);

  Future<String> sonuc(WidgetTester t, String etiket) async {
    await gor(t, find.text(etiket));
    final satir = find.ancestor(of: find.text(etiket), matching: find.byType(Row)).first;
    final metinler = t.widgetList<Text>(find.descendant(of: satir, matching: find.byType(Text))).map((m) => m.data).toList();
    return metinler.last!;
  }

  testWidgets('dört deney de dar ekranda hatasız açılır', (t) async {
    await ac(t);
    for (final d in deneyler) {
      await gor(t, find.text(d.baslik));
      await t.tap(find.text(d.baslik));
      await t.pumpAndSettle();
      expect(find.byType(LineChart), findsWidgets, reason: d.baslik);
      expect(find.text('Yeniden örnekle'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('MLT: yeniden örnekleme sonucu değiştirir; teorik σ/√n gösterilir', (t) async {
    await ac(t);
    await t.tap(find.text('Merkezî limit teoremi'));
    await t.pumpAndSettle();
    final once = await sonuc(t, 'Ortalamaların ortalaması');
    expect(await sonuc(t, 'Ortalamaların std. sapması'), contains('σ/√n = 3.5355')); // üstel σ = 5, n = 2
    await t.tap(find.text('Yeniden örnekle'));
    await t.pumpAndSettle();
    expect(await sonuc(t, 'Ortalamaların ortalaması'), isNot(once));
  });

  testWidgets('güven aralığı kapsamı: 5000 aralıkta oran gösterilir', (t) async {
    await ac(t);
    await gor(t, find.text('Güven aralığı kapsamı'));
    await t.tap(find.text('Güven aralığı kapsamı'));
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<Kitle>));
    await t.pumpAndSettle();
    await t.tap(find.text('Normal (μ = 50, σ = 10)').last);
    await t.pumpAndSettle();
    expect(await sonuc(t, 'Hedef'), '%95');
    // Normal kitlede t aralığı tam: 5000 aralıkta kapsama %95 civarı.
    final kapsam = double.parse((await sonuc(t, '5000 aralıkta kapsama')).substring(1));
    expect(kapsam, inInclusiveRange(93.5, 96.5));
  });
}
