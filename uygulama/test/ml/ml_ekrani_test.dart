import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/makine_ogrenmesi/ml_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'makine_ogrenmesi_test.dart' show ornekVeri;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> ac(WidgetTester t, Widget ekran) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: ekran));
    await t.pumpAndSettle();
  }

  Future<void> dokun(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> sec(WidgetTester t, String etiket, String deger) async {
    await dokun(t, find.widgetWithText(DropdownButtonFormField<String>, etiket));
    await t.tap(find.text(deger).last);
    await t.pumpAndSettle();
  }

  /// Sonuçlar tembel listenin altında: kaydırarak bul.
  Future<void> gor(WidgetTester t, Finder f) =>
      t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);

  Future<void> cip(WidgetTester t, List<String> adlar) async {
    for (final a in adlar) {
      await dokun(t, find.widgetWithText(FilterChip, a));
      expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, a)).selected, isTrue);
    }
  }

  testWidgets('veri yokken yönlendirme', (t) async {
    await ac(t, const LojistikEkrani());
    expect(find.text('Önce veri ekle'), findsOneWidget);
  });

  group('veriyle (360 dp)', () {
    setUp(() => VeriDeposu.ornek.ekle(ornekVeri()));
    tearDown(VeriDeposu.ornek.temizle);

    testWidgets('modül listesi', (t) async {
      await ac(t, const MlEkrani());
      expect(find.text('Karar ağacı'), findsOneWidget);
      await dokun(t, find.text('Temel bileşenler analizi (PCA)'));
      expect(find.text('Modeli kur'), findsOneWidget);
    });

    testWidgets('lojistik regresyon', (t) async {
      await ac(t, const LojistikEkrani());
      expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      await sec(t, 'Sonuç (iki değerli)', 'ikili');
      await cip(t, ['x1', 'x2']);
      await dokun(t, find.text('Modeli kur'));
      await gor(t, find.textContaining('Modellenen: P(ikili = 1)'));
      await gor(t, find.text('Sabit'));
      await gor(t, find.text('KARMAŞIKLIK MATRİSİ'));
      expect(t.takeException(), isNull);
    });

    testWidgets('k-ortalamalar', (t) async {
      await ac(t, const KOrtalamalarEkrani());
      await cip(t, ['b1', 'b2']);
      await dokun(t, find.text('Modeli kur'));
      await gor(t, find.textContaining('120 gözlem 3 kümeye ayrıldı'));
      await gor(t, find.text('DİRSEK GRAFİĞİ'));
      expect(t.takeException(), isNull);
    });

    testWidgets('karar ağacı', (t) async {
      await ac(t, const KararAgaciEkrani());
      await sec(t, 'Sonuç (sınıf)', 'sinif');
      await cip(t, ['x1', 'x2', 'x3']);
      await dokun(t, find.text('Modeli kur'));
      await gor(t, find.textContaining('yaprak. Doğru sınıflama'));
      await gor(t, find.textContaining('x1 ≤').first);
      expect(t.takeException(), isNull);
    });

    testWidgets('PCA ve hata mesajı', (t) async {
      await ac(t, const PcaEkrani());
      await cip(t, ['x1', 'x4']);
      await dokun(t, find.text('Modeli kur'));
      await gor(t, find.textContaining('İlk iki bileşen değişimin %100'));
      await gor(t, find.text('BİLEŞEN PUANLARI'));
      expect(t.takeException(), isNull);
    });
  });
}
