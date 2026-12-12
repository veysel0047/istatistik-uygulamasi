import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/analiz_ekrani.dart';
import 'package:istatistik_app/cekirdek/depolama/csv_okuyucu.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/depolama/yedek.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:istatistik_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await VeriDeposu.ornek.yukle();
    Kabuk.sekme.value = Sekme.anaSayfa.index;
  });

  group('CSV', () {
    test('noktalı virgül, ondalık virgül, BOM, boş hücre, tırnak', () {
      final v = csvOku('﻿boy;ad;not\r\n170,5;"Ali; Veli";80\r\n165;Ayşe;\r\n\r\n');
      expect(v.keys, ['boy', 'ad', 'not']);
      expect(v['boy'], [170.5, 165]);
      expect(v['ad'], ['Ali; Veli', 'Ayşe']);
      expect(v['not'], [80, null]);
    });

    test('virgüllü CSV: "1,5" metin kalır, aynı adlı sütunlar ayrılır', () {
      final v = csvOku('x,x,y\n1,2,"1,5"\n3,4,"a ""b"""\n');
      expect(v.keys, ['x', 'x.1', 'y']);
      expect(v['x.1'], [2, 4]);
      expect(v['y'], ['1,5', 'a "b"']);
    });

    test('sekmeyle ayrılmış, eksik hücreli satır', () {
      final v = csvOku('a\tb\n1\t2\n3\n');
      expect(v['b'], [2, null]);
    });

    test('yalnız başlık varsa anlaşılır hata', () {
      expect(() => csvOku('a;b\n'), throwsA(isA<CsvHatasi>()));
    });
  });

  group('veri deposu', () {
    test('değişiklikler kaydedilir ve yeniden açılınca geri gelir', () async {
      VeriDeposu.ornek.ekle({'x': [1, 2.5, null, 'E']});
      await VeriDeposu.ornek.kaydedildi;
      await VeriDeposu.ornek.yukle();
      expect(VeriDeposu.ornek.veri, {'x': [1, 2.5, null, 'E']});
    });

    test('telefonda dosyaya yazar, eski kaydı taşır; arka arkaya değişiklikte son hâl kalır', () async {
      final klasor = Directory.systemTemp.createTempSync('veri');
      final eski = VeriDeposu.klasor;
      VeriDeposu.klasor = () async => klasor.path;
      addTearDown(() {
        VeriDeposu.klasor = eski;
        klasor.deleteSync(recursive: true);
      });
      SharedPreferences.setMockInitialValues({'veri': '{"eski":[1]}'});
      await VeriDeposu.ornek.yukle();
      expect(VeriDeposu.ornek.veri, {'eski': [1]});
      for (var i = 0; i < 5; i++) {
        VeriDeposu.ornek.sutunYaz('s', [i]);
      }
      await VeriDeposu.ornek.kaydedildi;
      expect(jsonDecode(File('${klasor.path}/veri.json').readAsStringSync()), {'eski': [1], 's': [4]});
      expect((await SharedPreferences.getInstance()).getString('veri'), isNull);
      expect(VeriDeposu.ornek.kayitHatasi, isNull);
      // Yedek, dosyadaki veriyi de içerir ve geri yüklenince dosyaya yazılır.
      final yedek = await yedekOlustur();
      VeriDeposu.ornek.temizle();
      await yedektenYukle(yedek);
      expect(VeriDeposu.ornek.veri, {'eski': [1], 's': [4]});
      expect(jsonDecode(File('${klasor.path}/veri.json').readAsStringSync()), {'eski': [1], 's': [4]});
    });

    test('kaydedilemezse kullanıcıya söylenir', () async {
      final eski = VeriDeposu.klasor;
      VeriDeposu.klasor = () async => '/olmayan/klasor/burada';
      addTearDown(() {
        VeriDeposu.klasor = eski;
        VeriDeposu.ornek.kayitHatasi = null;
      });
      VeriDeposu.ornek.ekle({'x': [1]});
      await VeriDeposu.ornek.kaydedildi;
      expect(VeriDeposu.ornek.kayitHatasi, contains('kaydedilemedi'));
    });

    test('tümünü sil geri alınabilir, sütun sırası korunur', () {
      final d = VeriDeposu.ornek..ekle({'a': [1], 'b': [2], 'c': [3]});
      final once = d.sil('b');
      expect(d.veri.keys, ['a', 'c']);
      d.geriYukle(once);
      expect(d.veri.keys, ['a', 'b', 'c']);
      final hepsi = d.temizle();
      expect(d.bos, isTrue);
      d.geriYukle(hepsi);
      expect(d.veri.keys, ['a', 'b', 'c']);
    });

    test('bozuk kayıt uygulamayı düşürmez', () async {
      SharedPreferences.setMockInitialValues({'veri': '{bozuk'});
      await VeriDeposu.ornek.yukle();
      expect(VeriDeposu.ornek.bos, isTrue);
    });
  });

  test('α yorumu değiştirir', () {
    final veri = {'x': <dynamic>[1.0, 2.0, 3.0, 4.0, 5.6]};
    // p ≈ 0.0197: 0.05'te anlamlı, 0.01'de değil
    final p5 = hesapla('t_tek', veri, {'sutun': 'x', 'mu': 0, 'alfa': 0.05});
    final p1 = hesapla('t_tek', veri, {'sutun': 'x', 'mu': 0, 'alfa': 0.01});
    expect(p5['yorum'], contains('anlamlı.'));
    expect(p5['yorum'], contains('α = 0.05'));
    expect(p1['yorum'], contains('anlamlı değil'));
  });

  testWidgets('Analiz Merkezi: kategoriler, arama, telefonda hesap ve sonuç', (t) async {
    VeriDeposu.ornek.ekle({'a': [1, 2, 3, 4, 5.5], 'b': [2, 2, 4, 5, 7]});
    await t.pumpWidget(const IstatistikApp());
    await t.tap(find.text('Analiz').last);
    await t.pumpAndSettle();
    expect(find.text('HİPOTEZ TESTLERİ'), findsOneWidget);

    await t.enterText(find.byType(TextField).first, 'eşleş');
    await t.pumpAndSettle();
    expect(find.text('Eşleştirilmiş t-testi'), findsOneWidget);
    expect(find.text('Korelasyon'), findsNothing);

    await t.tap(find.text('Eşleştirilmiş t-testi'));
    await t.pumpAndSettle();
    expect(find.text('Hesap bu cihazda yapılır; veri hiçbir yere gönderilmez.'), findsOneWidget);
    await t.tap(find.text('0.01'));
    await t.tap(find.text('Hesapla'));
    await t.pumpAndSettle();
    expect(find.textContaining('α = 0.01'), findsOneWidget);
  });

  testWidgets('Tümünü sil → Geri al çubuğu veriyi geri getirir', (t) async {
    VeriDeposu.ornek.ekle({'a': [1, 2], 'b': [3, 4]});
    await t.pumpWidget(const IstatistikApp());
    await t.tap(find.text('Veri'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Tümünü sil'));
    await t.pumpAndSettle();
    expect(VeriDeposu.ornek.bos, isTrue);
    expect(find.text('Tüm veriler silindi'), findsOneWidget);
    await t.tap(find.text('Geri al'));
    await t.pumpAndSettle();
    expect(VeriDeposu.ornek.veri.keys, ['a', 'b']);
  });

  test('Türkçe sadeleştirme', () {
    expect(sadelestir('İLİŞKİ Çözüm'), 'iliski cozum');
  });
}
