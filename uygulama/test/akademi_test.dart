import 'dart:convert';
import 'dart:io';

import 'package:flutter_math_fork/tex.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/tercihler.dart';
import 'package:istatistik_app/cekirdek/icerik/akademi_icerigi.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/akademi/akademi_ekrani.dart';
import 'package:istatistik_app/moduller/kutuphane/kutuphane_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final dersler = [
    for (final d in jsonDecode(File('assets/icerik/akademi/dersler.json').readAsStringSync()) as List)
      Ders.fromJson(d as Map<String, dynamic>),
  ];
  final terimler = [
    for (final t in jsonDecode(File('assets/icerik/kutuphane/terimler.json').readAsStringSync()) as List)
      Terim.fromJson(t as Map<String, dynamic>),
  ];
  void texGecerli(String tex) =>
      expect(() => TexParser(tex, const TexParserSettings()).parse(), returnsNormally, reason: tex);

  test('dersler: benzersiz kimlik, dolu bölümler, geçerli sorular, çözülen bağlantılar', () {
    expect(dersler.map((d) => d.kimlik).toSet(), hasLength(dersler.length));
    for (final d in dersler) {
      expect(d.bolumler, isNotEmpty, reason: d.kimlik);
      expect(d.sorular.length, greaterThanOrEqualTo(3), reason: d.kimlik);
      for (final b in d.bolumler) {
        if (b.tex != null) texGecerli(b.tex!);
      }
      for (final s in d.sorular) {
        expect(s.secenekler.length, greaterThanOrEqualTo(2), reason: s.soru);
        expect(s.secenekler.toSet(), hasLength(s.secenekler.length), reason: s.soru);
        expect(s.dogru, inInclusiveRange(0, s.secenekler.length - 1), reason: s.soru);
      }
      for (final b in d.ilgili) {
        expect(baglantiCoz(b), isNotNull, reason: '${d.kimlik} → ${b.tur}:${b.ad}');
      }
    }
  });

  test('sözlük: benzersiz terimler, geçerli formül ve bağlantılar', () {
    expect(terimler.map((t) => t.terim).toSet(), hasLength(terimler.length));
    final kimlikler = {for (final d in dersler) d.kimlik};
    for (final t in terimler) {
      if (t.tex != null) texGecerli(t.tex!);
      if (t.ders != null) expect(kimlikler, contains(t.ders), reason: t.terim);
      if (t.yontem != null) expect(baglantiCoz((tur: 'yontem', ad: t.yontem!)), isNotNull, reason: t.terim);
    }
  });

  test('Türkçe sıralama ve arama', () {
    final s = ['Ölçek', 'Çarpıklık', 'Ortalama', 'İlişki', 'Işık', 'Cohen d', 'Zaman']..sort(turkceKarsilastir);
    expect(s, ['Cohen d', 'Çarpıklık', 'Işık', 'İlişki', 'Ortalama', 'Ölçek', 'Zaman']);
    final guc = terimler.firstWhere((t) => t.terim.startsWith('Güç'));
    expect(guc.eslesir('power'), isTrue);
    expect(guc.eslesir('GÜÇ'), isTrue);
    expect(terimler.firstWhere((t) => t.terim.startsWith('İ') || t.terim.startsWith('I'), orElse: () => guc).eslesir(''), isTrue);
  });

  test('kaynakça yöntem sayfalarındaki künyeleri tekilleştirir', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final k = await kaynakca();
    expect(k, isNotEmpty);
    expect(k.map((e) => e.kunye).toSet(), hasLength(k.length));
    expect(k.every((e) => e.yontemler.isNotEmpty), isTrue);
  });

  Future<void> ac(WidgetTester t, Widget ekran) async {
    t.view.physicalSize = const Size(1080, 2400); // 360 dp
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Tercihler.ornek.yukle();
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: ekran));
    await t.pumpAndSettle();
  }

  testWidgets('ders: soru yanıtlanır, açıklama görünür; tamamlama kalıcıdır', (t) async {
    await ac(t, const AkademiEkrani());
    expect(find.text('0 / ${dersler.length} ders tamamlandı'), findsOneWidget);
    await t.tap(find.text(dersler.first.baslik));
    await t.pumpAndSettle();

    final ilkSoru = dersler.first.sorular.first;
    final yanlis = ilkSoru.secenekler[(ilkSoru.dogru + 1) % ilkSoru.secenekler.length];
    final liste = find.byType(Scrollable).first;
    await t.scrollUntilVisible(find.text('1. ${ilkSoru.soru}'), 200, scrollable: liste);
    // Aynı seçenek sonraki sorularda da geçebilir: yalnız ilk sorunun kartındakine dokunulur.
    Finder secenek(String metin) => find.descendant(
        of: find.ancestor(of: find.text('1. ${ilkSoru.soru}'), matching: find.byType(Card)), matching: find.text(metin));
    await t.ensureVisible(secenek(yanlis));
    await t.pumpAndSettle();
    await t.tap(secenek(yanlis));
    await t.pumpAndSettle();
    expect(find.textContaining('Yanlış. Doğru cevap'), findsOneWidget);
    expect(find.text(ilkSoru.aciklama), findsOneWidget);
    await t.tap(find.text('Yeniden dene'));
    await t.pumpAndSettle();
    await t.ensureVisible(secenek(ilkSoru.secenekler[ilkSoru.dogru]));
    await t.pumpAndSettle();
    await t.tap(secenek(ilkSoru.secenekler[ilkSoru.dogru]));
    await t.pumpAndSettle();
    expect(find.text('Doğru!'), findsOneWidget);

    await t.scrollUntilVisible(find.text('Dersi tamamladım'), 300, scrollable: liste);
    await t.tap(find.text('Dersi tamamladım'));
    await t.pumpAndSettle();
    expect(Tercihler.ornek.tamamlananDersler, {dersler.first.kimlik});
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('tamamlanan_dersler'), [dersler.first.kimlik]);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('1 / ${dersler.length} ders tamamlandı'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('kütüphane: sözlükte arama, yöntem ve kaynakça sekmeleri', (t) async {
    await ac(t, const KutuphaneEkrani());
    expect(find.text('${terimler.length} terim'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'power');
    await t.pumpAndSettle();
    expect(find.text('1 terim'), findsOneWidget);
    await t.tap(find.text('Güç (test gücü)'));
    await t.pumpAndSettle();
    expect(find.textContaining('Ders: Hata türleri'), findsOneWidget);

    await t.tap(find.text('Yöntemler'));
    await t.pumpAndSettle();
    expect(find.text('Tek örneklem t-testi'), findsOneWidget);
    await t.tap(find.text('Kaynakça'));
    await t.pumpAndSettle();
    expect(find.textContaining('Doğrulanmadı'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
