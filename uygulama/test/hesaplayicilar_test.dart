import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/ayarlar.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/hesaplayicilar/hesaplayicilar_ekrani.dart';
import 'package:istatistik_app/moduller/hesaplayicilar/tablolar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> ac(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Ayarlar.ornek.yukle();
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const HesaplayicilarEkrani()));
    await t.pumpAndSettle();
  }

  Finder deger(String v) => find.byWidgetPredicate((w) => w is SelectableText && w.data == v);

  testWidgets('her hesaplayıcı varsayılan girdilerle hatasız sonuç verir', (t) async {
    await ac(t);
    for (final h in hesaplayicilar) {
      await t.scrollUntilVisible(find.text(h.baslik), 200);
      await t.tap(find.text(h.baslik));
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.error_outline), findsNothing, reason: h.baslik);
      expect(find.byType(SelectableText), findsWidgets, reason: h.baslik);
      await t.pageBack();
      await t.pumpAndSettle();
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('örneklem büyüklüğü: d = 0,5, güç 0,80 → bağımsızda grup başına 64', (t) async {
    await ac(t);
    await t.scrollUntilVisible(find.text('t-testi için örneklem büyüklüğü'), 200);
    await t.tap(find.text('t-testi için örneklem büyüklüğü'));
    await t.pumpAndSettle();
    expect(deger('34'), findsOneWidget); // tek örneklem
    await t.tap(find.text('Tek örneklem / eşleştirilmiş'));
    await t.pumpAndSettle();
    await t.tap(find.text('Bağımsız iki grup (eşit n)').last);
    await t.pumpAndSettle();
    expect(deger('64'), findsOneWidget);
    expect(deger('128'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextField, 'Hedef güç'), '1,5');
    await t.pumpAndSettle();
    expect(find.textContaining('Hedef güç α ile 1 arasında'), findsOneWidget);
  });

  testWidgets('tam sayı beklenen alanda ondalık girilince uyarır', (t) async {
    await ac(t);
    await t.tap(find.text('Ortalama için güven aralığı'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'n'), '10.5');
    await t.pumpAndSettle();
    expect(find.text('n tam sayı olmalı'), findsOneWidget);
  });

  test('kritik değer tabloları bilinen değerleri verir', () {
    String hucre(Tablo tb, String satir, int sutun, {double fAlfa = .05}) {
      final v = tabloVerisi(tb, fAlfa: fAlfa);
      final s = v.satirlar.firstWhere((s) => s.$1 == satir);
      return s.$2[sutun].toStringAsFixed(v.basamak);
    }

    expect(hucre(Tablo.z, '1.9', 6), '0.9750');
    expect(hucre(Tablo.t, '10', 2), '2.228');
    expect(hucre(Tablo.t, '∞', 1), '1.645');
    expect(hucre(Tablo.kiKare, '1', 5), '3.841');
    expect(hucre(Tablo.kiKare, '10', 0), '2.156');
    expect(hucre(Tablo.f, '12', 2), '3.49');
    expect(hucre(Tablo.f, '30', 0, fAlfa: .01), '7.56');
  });

  testWidgets('tablolar ekranı dört tabloyu da çizer', (t) async {
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const TablolarEkrani()));
    await t.pumpAndSettle();
    for (final ad in ['z', 'χ²', 'F', 't']) {
      await t.tap(find.text(ad));
      await t.pumpAndSettle();
      expect(find.byType(DataTable), findsOneWidget);
    }
    expect(find.text('2.228'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
