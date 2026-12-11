import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/ayarlar.dart';
import 'package:istatistik_app/cekirdek/ayarlar/tercihler.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/depolama/yedek.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/main.dart';
import 'package:istatistik_app/moduller/ayarlar/ayarlar_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final a = Ayarlar.ornek;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await a.yukle();
  });

  test('ayarlar kaydedilir ve yeniden açılışta geri gelir', () async {
    await a.guncelle((a) => a
      ..vurgu = vurguRenkleri[2].$2
      ..yaziOlcegi = 1.3
      ..animasyonAzalt = true
      ..modulGorunumu = ModulGorunumu.liste
      ..mod = KullaniciModu.akademik
      ..alfa = 0.01
      ..ondalik = 2
      ..histogramKutu = 20
      ..regresyonCizgisi = false);
    await a.sifirla();
    expect((a.alfa, a.ondalik, a.mod), (0.05, 4, KullaniciModu.orta));

    await a.guncelle((a) => a
      ..alfa = 0.01
      ..ondalik = 2
      ..mod = KullaniciModu.akademik);
    a.alfa = 0.1; // bellekteki değer bozulsa da kayıttan geri gelmeli
    await a.yukle();
    expect((a.alfa, a.ondalik, a.mod), (0.01, 2, KullaniciModu.akademik));
  });

  test('bozuk kayıt varsayılana düşer', () async {
    SharedPreferences.setMockInitialValues({'ayar_mod': -1, 'ayar_modul_gorunumu': 7});
    await a.yukle();
    expect((a.mod, a.modulGorunumu), (KullaniciModu.orta, ModulGorunumu.kart));
  });

  test('yedek → sil → geri yükle gidiş-dönüş', () async {
    VeriDeposu.ornek.temizle();
    VeriDeposu.ornek.sutunYaz('boy', [170, 180]);
    await Tercihler.ornek.favoriDegistir('t_tek', 'Tek örneklem t-testi');
    await a.guncelle((a) => a.ondalik = 3);
    await Tema.sec(TemaSecimi.koyu);

    final yedek = await yedekOlustur();
    expect(jsonDecode(yedek)['tur'], 'istatistik-yedek');

    VeriDeposu.ornek.temizle();
    await Tercihler.ornek.favoriDegistir('t_tek', '');
    await a.sifirla();
    await Tema.sec(TemaSecimi.acik);

    await yedektenYukle(yedek);
    expect(VeriDeposu.ornek.veri['boy'], [170, 180]);
    expect(Tercihler.ornek.favoriMi('t_tek'), isTrue);
    expect(a.ondalik, 3);
    expect(Tema.secim.value, TemaSecimi.koyu);
  });

  test('geçersiz yedek hiçbir şeye dokunmaz', () async {
    VeriDeposu.ornek.temizle();
    VeriDeposu.ornek.sutunYaz('x', [1]);
    for (final bozuk in ['', 'merhaba', '{"tur":"baska"}', '[1,2]', '{"tur":"istatistik-yedek","kayitlar":{"a":"1","b":[1]}}']) {
      await expectLater(yedektenYukle(bozuk), throwsA(isA<YedekHatasi>()));
    }
    expect(VeriDeposu.ornek.veri.keys, ['x']);
  });

  testWidgets('ayarlar ekranından vurgu rengi ve yazı boyutu tüm uygulamaya uygulanır', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(const IstatistikApp());
    await t.pumpAndSettle();

    final ilk = Theme.of(t.element(find.byType(Scaffold).first)).colorScheme.primary;
    await t.tap(find.text('Ayarlar').last);
    await t.pumpAndSettle();
    expect(find.byType(AyarlarEkrani), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Mavi vurgu rengi'));
    await t.pumpAndSettle();
    expect(Theme.of(t.element(find.byType(AyarlarEkrani))).colorScheme.primary, isNot(ilk));
    expect(a.vurgu, vurguRenkleri[2].$2);

    await t.tap(find.text('Yazı boyutu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Çok büyük'));
    await t.pumpAndSettle();
    expect(MediaQuery.textScalerOf(t.element(find.byType(AyarlarEkrani))).scale(10), closeTo(13, 1e-9));
    expect(t.takeException(), isNull);
  });
}
