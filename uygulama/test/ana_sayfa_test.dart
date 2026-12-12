import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/tercihler.dart';
import 'package:istatistik_app/cekirdek/bilesenler/modul_karti.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/grafik/grafik_cizimleri.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:istatistik_app/main.dart';
import 'package:istatistik_app/moduller/ana_sayfa/ana_sayfa.dart';
import 'package:istatistik_app/moduller/modul_kaydi.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> ac(WidgetTester t, {Size boyut = const Size(390, 844)}) async {
  t.view.physicalSize = boyut;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const IstatistikApp());
  await t.pumpAndSettle();
}

Future<void> sifirla([Map<String, Object> kayit = const {}]) async {
  SharedPreferences.setMockInitialValues(kayit);
  await Tercihler.ornek.yukle();
  Kabuk.sekme.value = Sekme.anaSayfa.index;
  VeriDeposu.ornek.temizle();
}

void main() {
  setUp(sifirla);

  testWidgets('ana sayfa: başlık, arama, hızlı erişim ve çalışan modüller', (t) async {
    await ac(t);
    expect(find.text('İstatistik'), findsOneWidget);
    expect(find.text('Analiz veya modül ara'), findsOneWidget);
    for (final k in ['Elle gir', 'Dosya yükle', 'Analize başla']) {
      expect(find.text(k), findsOneWidget);
    }
    expect(find.byType(ModulKarti), findsNWidgets(moduller.length));
    // Favori ve son kullanılan yokken bu bölümler hiç görünmez.
    expect(find.text('FAVORİ ARAÇLAR'), findsNothing);
    expect(find.text('SON KULLANILANLAR'), findsNothing);
  });

  testWidgets('modül kartı ilgili sekmeye götürür, geri tuşu ana sayfaya döner', (t) async {
    await ac(t);
    await t.tap(find.text('Veri Yönetimi'));
    await t.pumpAndSettle();
    expect(Kabuk.sekme.value, Sekme.veri.index);
    expect(find.text('Verilerim'), findsOneWidget);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(Kabuk.sekme.value, Sekme.anaSayfa.index);
  });

  testWidgets('Grafik Stüdyosu: üç grafik kartı, her biri düzenleyicide açılır', (t) async {
    VeriDeposu.ornek.ekle({'x': [1, 2, 2, 3, 9]});
    await ac(t);
    await t.tap(find.text('Grafik Stüdyosu'));
    await t.pumpAndSettle();
    expect(find.text('Grafik çizmek için önce veri ekle'), findsNothing);
    for (final g in ['Histogram', 'Kutu grafiği', 'Saçılım grafiği']) {
      expect(find.widgetWithText(ModulKarti, g), findsOneWidget);
    }
    await t.tap(find.text('Kutu grafiği'));
    await t.pumpAndSettle();
    // İlk sayısal sütun seçili gelir; grafik hesapla demeden çizilir.
    expect(find.byType(KutuGrafigi), findsOneWidget);
    expect(find.text('PNG'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Grafik Stüdyosu veri yokken Veri sekmesine yönlendirir', (t) async {
    await ac(t);
    await t.tap(find.text('Grafik Stüdyosu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Veri ekle'));
    await t.pumpAndSettle();
    expect(Kabuk.sekme.value, Sekme.veri.index);
    expect(find.text('Verilerim'), findsOneWidget);
  });

  testWidgets('düzenle: gizle ve sabitle, kaydedince kalıcı olur', (t) async {
    await ac(t);
    await t.tap(find.text('Düzenle'));
    await t.pumpAndSettle();

    await t.tap(find.bySemanticsLabel('Grafik Stüdyosu ana sayfada görünsün'));
    await t.tap(find.descendant(
      of: find.widgetWithText(ListTile, 'Analiz Merkezi'),
      matching: find.byTooltip('Büyük kart olarak sabitle'),
    ));
    await t.pump();
    await t.tap(find.widgetWithText(FilledButton, 'Kaydet'));
    await t.pumpAndSettle();

    expect(find.byType(ModulKarti), findsNWidgets(moduller.length - 1));
    expect(find.text('Grafik Stüdyosu'), findsNothing);
    final genis = t.widget<ModulKarti>(find.widgetWithText(ModulKarti, 'Analiz Merkezi'));
    expect(genis.genis, isTrue);

    // Uygulama yeniden açılmış gibi tercihleri diskten oku
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('modul_gizli'), ['grafik']);
    expect(p.getStringList('modul_sabit'), ['analiz']);
  });

  testWidgets('favoriler ve son kullanılanlar diskten gelir', (t) async {
    await sifirla({
      'favoriler': '{"korelasyon":"Korelasyon"}',
      'son_kullanilanlar': '[{"ad":"t_tek","baslik":"Tek örneklem t-testi","zaman":"2026-01-01T10:00:00.000"}]',
    });
    await ac(t, boyut: const Size(390, 1800)); // liste tembel kurulur; hepsi ekrana sığsın
    expect(find.text('FAVORİ ARAÇLAR'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Korelasyon'), findsOneWidget);
    expect(find.text('SON KULLANILANLAR'), findsOneWidget);
    expect(find.text('Tek örneklem t-testi'), findsOneWidget);
    expect(find.text('01.01.2026'), findsOneWidget);
  });

  testWidgets('telefonda alt çubuk, tablette yan ray', (t) async {
    await ac(t);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await ac(t, boyut: const Size(1024, 768));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('büyük yazı boyutunda (%200) ana sayfa taşmaz', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await ac(t);
    expect(t.takeException(), isNull);
  });

  group('tercihler', () {
    test('son kullanılanlar tekrarsız ve en fazla 8', () async {
      final tr = Tercihler.ornek;
      for (var i = 0; i < 10; i++) {
        await tr.kullanildi('a$i', 'A$i');
      }
      await tr.kullanildi('a5', 'A5');
      expect(tr.sonKullanilanlar.length, 8);
      expect(tr.sonKullanilanlar.first.ad, 'a5');
      expect(tr.sonKullanilanlar.where((s) => s.ad == 'a5').length, 1);
    });

    test('sıralama: kullanıcı sırası önce, yeni modül sonda', () async {
      await Tercihler.ornek.moduluDuzenle(sira: ['grafik', 'analiz'], gizli: {}, sabit: {});
      expect(Tercihler.ornek.sirala(['analiz', 'veri', 'grafik']), ['grafik', 'analiz', 'veri']);
    });

    test('gizlenen modül sabit kalamaz', () async {
      await Tercihler.ornek.moduluDuzenle(sira: [], gizli: {'veri'}, sabit: {'veri', 'analiz'});
      expect(Tercihler.ornek.sabitModuller, {'analiz'});
    });

    test('favori ekle / çıkar', () async {
      await Tercihler.ornek.favoriDegistir('anova', 'ANOVA');
      expect(Tercihler.ornek.favoriMi('anova'), isTrue);
      await Tercihler.ornek.favoriDegistir('anova', 'ANOVA');
      expect(Tercihler.ornek.favoriMi('anova'), isFalse);
    });
  });

  test('geçen süre Türkçe', () {
    final s = DateTime(2026, 5, 10, 12);
    expect(gecenSure(s, s.add(const Duration(seconds: 20))), 'az önce');
    expect(gecenSure(s, s.add(const Duration(minutes: 5))), '5 dk önce');
    expect(gecenSure(s, s.add(const Duration(hours: 3))), '3 sa önce');
    expect(gecenSure(s, s.add(const Duration(days: 2))), '2 gün önce');
    expect(gecenSure(s, s.add(const Duration(days: 30))), '10.05.2026');
  });

  testWidgets('Öğren sekmesi Akademi\'yi açar', (t) async {
    await ac(t);
    await t.tap(find.text('Öğren'));
    await t.pumpAndSettle();
    expect(Kabuk.sekme.value, Sekme.ogren.index);
    expect(find.text('İstatistik Akademisi'), findsWidgets);
    expect(find.textContaining('ders tamamlandı'), findsOneWidget);
  });
}
