import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/asistan/yontem_secici.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/kod/kod_uretici.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/asistan/asistan_ekrani.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final dersler = {
    for (final d in jsonDecode(File('assets/icerik/akademi/dersler.json').readAsStringSync()) as List) d['kimlik'],
  };

  /// Tüm cevap yollarını gezer; her yol bir öneriyle bitmeli.
  Map<String, Oneri> yollar() {
    final sonuc = <String, Oneri>{};
    void gez(Map<String, String> c, int derinlik) {
      expect(derinlik, lessThan(8), reason: '$c');
      final a = sonrakiAdim(c);
      if (a.oneri != null) {
        sonuc[c.values.join(' > ')] = a.oneri!;
        return;
      }
      final s = a.soru!;
      expect(s.secenekler.map((e) => e.deger).toSet(), hasLength(s.secenekler.length));
      for (final e in s.secenekler) {
        gez({...c, s.kimlik: e.deger}, derinlik + 1);
      }
    }

    gez({}, 0);
    return sonuc;
  }

  test('her cevap yolu geçerli bir öneriyle biter', () {
    final y = yollar();
    expect(y.length, greaterThan(20));
    for (final MapEntry(key: yol, value: o) in y.entries) {
      expect(o.neden, isNotEmpty, reason: yol);
      if (o.analiz != null) expect(yerelKatalog.any((a) => a['ad'] == o.analiz), isTrue, reason: yol);
      if (o.kod != null) expect(kodSablonu(o.kod!), isNotNull, reason: yol);
      if (o.ders != null) expect(dersler, contains(o.ders), reason: yol);
      // Uygulamada olmayan bir yöntem öneriliyorsa bu açıkça söylenir.
      if (o.analiz == null) expect(o.not, contains('henüz yok'), reason: yol);
    }
  });

  test('tipik senaryolar', () {
    Oneri oneri(Map<String, String> c) => sonrakiAdim(c).oneri!;
    expect(oneri({'amac': 'karsilastir', 'olcek': 'sayisal', 'grup': 'iki', 'tasarim': 'bagimsiz', 'normal': 'evet'}).analiz,
        't_bagimsiz');
    expect(oneri({'amac': 'karsilastir', 'olcek': 'sayisal', 'grup': 'iki', 'tasarim': 'bagimsiz', 'normal': 'hayir'}).kod,
        'mann_whitney');
    expect(oneri({'amac': 'karsilastir', 'olcek': 'sayisal', 'grup': 'iki', 'tasarim': 'eslestirilmis', 'normal': 'evet'}).analiz,
        't_eslestirilmis');
    expect(oneri({'amac': 'karsilastir', 'olcek': 'sayisal', 'grup': 'cok', 'tasarim': 'bagimsiz', 'normal': 'hayir'}).kod,
        'kruskal_wallis');
    expect(oneri({'amac': 'karsilastir', 'olcek': 'kategorik'}).analiz, 'ki_kare');
    // Sıralama ölçeğinde normallik sorulmaz, parametrik olmayan test önerilir.
    expect(oneri({'amac': 'karsilastir', 'olcek': 'siralama', 'grup': 'iki', 'tasarim': 'eslestirilmis'}).kod, 'wilcoxon');
    // "Bilmiyorum": parametrik test, ama önce normalliği kontrol etmesi söylenir.
    final b = oneri({'amac': 'karsilastir', 'olcek': 'sayisal', 'grup': 'tek', 'normal': 'bilmiyorum'});
    expect(b.analiz, 't_tek');
    expect(b.neden.first, contains('Normallik'));
    // Kategorik + sayısal ilişki bir grup karşılaştırmasına döner.
    expect(sonrakiAdim({'amac': 'iliski', 'turler': 'karma'}).soru!.kimlik, 'grup');
    expect(oneri({'amac': 'iliski', 'turler': 'ikiSayisal', 'normal': 'hayir'}).kod, 'spearman');
    expect(oneri({'amac': 'tahmin', 'sonuc': 'ikili'}).analiz, isNull);
  });

  testWidgets('asistan akışı: öneri, cevap değiştirme, koda geçiş (360 dp)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: const AsistanEkrani()));
    for (final c in ['Grupları ya da ölçümleri karşılaştırmak', 'Sayısal (aralık/oran)', 'İki grup ya da iki ölçüm', 'Farklı kişiler', 'Hayır']) {
      await t.ensureVisible(find.text(c));
      await t.pumpAndSettle();
      await t.tap(find.text(c));
      await t.pumpAndSettle();
    }
    expect(find.text('Mann-Whitney U testi'), findsOneWidget);
    expect(find.text('Analizi aç'), findsNothing); // uygulamada yok: sahte buton yok
    // Son cevabı değiştir: normallik sorusuna dönülür.
    await t.tap(find.text('Hayır'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Evet'));
    await t.tap(find.text('Evet'));
    await t.pumpAndSettle();
    expect(find.text('Bağımsız iki örneklem t testi (Welch)'), findsOneWidget);
    final kod = find.text('R / Python kodu');
    await t.scrollUntilVisible(kod, 200, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    await t.tap(kod);
    await t.pumpAndSettle();
    expect(find.textContaining('t.test('), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
