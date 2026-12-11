import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/ayarlar.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/yontem_detay/yontem_detay.dart';
import 'package:istatistik_app/sonuc_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final tTek = yerelKatalog.firstWhere((t) => t['ad'] == 't_tek');

  Future<void> ac(WidgetTester t, KullaniciModu mod) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Ayarlar.ornek.yukle();
    await Ayarlar.ornek.guncelle((a) => a.mod = mod);
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: YontemDetay(tanim: tTek)));
    // Varlık dosyası gerçek G/Ç ile okunur.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpAndSettle();
  }

  List<String> sekmeler(WidgetTester t) =>
      [for (final e in t.widgetList<Tab>(find.byType(Tab))) e.text!];

  testWidgets('kullanıcı modu hangi sekmelerin görüneceğini belirler', (t) async {
    await ac(t, KullaniciModu.baslangic);
    expect(sekmeler(t), ['Genel', 'Örnek', 'Yorum', 'Alıştırmalar']);
    expect(find.text('HİPOTEZLER'), findsNothing);

    await Ayarlar.ornek.guncelle((a) => a.mod = KullaniciModu.akademik);
    await t.pumpAndSettle();
    expect(sekmeler(t), ['Genel', 'Formüller', 'Örnek', 'Yorum', 'Kod', 'Alıştırmalar', 'İleri']);
    await t.dragUntilVisible(find.text('HİPOTEZLER'), find.byType(ListView).first, const Offset(0, -300));
    expect(find.text('HİPOTEZLER'), findsOneWidget);
    expect(find.byType(Math), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('örnek sekmesi örnek veriyle hesaplar, kod sekmesi dil değiştirir', (t) async {
    await ac(t, KullaniciModu.ileri);

    await t.tap(find.text('Örnek'));
    await t.pumpAndSettle();
    expect(find.text('puan'), findsOneWidget);
    await t.tap(find.text('Bu örnekle hesapla'));
    await t.pumpAndSettle();
    expect(find.byType(SonucEkrani), findsOneWidget);
    expect(find.textContaining('2.0647'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    await t.ensureVisible(find.text('Kod'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kod'));
    await t.pumpAndSettle();
    expect(find.textContaining('t.test(puan, mu = 70)'), findsOneWidget);
    await t.tap(find.text('Python'));
    await t.pumpAndSettle();
    expect(find.textContaining('ttest_1samp'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
