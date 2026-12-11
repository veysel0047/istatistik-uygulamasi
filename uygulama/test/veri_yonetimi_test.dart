import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/tercihler.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/veri/analiz_gecmisi.dart';
import 'package:istatistik_app/sonuc_ekrani.dart';
import 'package:istatistik_app/veri_ekrani.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final depo = VeriDeposu.ornek;

  Future<void> ac(WidgetTester t, Map<String, List<dynamic>> veri, [Widget ekran = const VeriEkrani()]) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Tercihler.ornek.yukle();
    depo.uygula(veri);
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: ekran));
    await t.pumpAndSettle();
  }

  Future<void> arac(WidgetTester t, String ad) async {
    await t.tap(find.byTooltip('Veri araçları'));
    await t.pumpAndSettle();
    await t.tap(find.text(ad));
    await t.pumpAndSettle();
  }

  testWidgets('tablo: hücre düzenleme, satır silme ve geri alma', (t) async {
    await ac(t, {'boy': [170, null, 180], 'grup': ['A', 'B']});
    await t.tap(find.text('Tablo'));
    await t.pumpAndSettle();
    expect(find.text('·'), findsNWidgets(2)); // boy[1] ve kısa grup sütununun 3. satırı

    await t.tap(find.text('180'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '185,5');
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(depo.veri['boy'], [170, null, 185.5]);
    expect(depo.veri['grup'], ['A', 'B', null]);

    await t.longPress(find.text('1'));
    await t.pumpAndSettle();
    expect(depo.veri['boy'], [null, 185.5]);
    await t.tap(find.text('Geri al'));
    await t.pumpAndSettle();
    expect(depo.veri['boy'], [170, null, 185.5]);

    await t.tap(find.text('Satır ekle'));
    await t.pumpAndSettle();
    expect(depo.veri['grup'], ['A', 'B', null, null]);
  });

  testWidgets('filtre önizlenir, uygulanır, geri alınır', (t) async {
    await ac(t, {'boy': [170, 165, 180], 'grup': ['A', 'B', 'A']});
    await arac(t, 'Filtrele');
    await t.enterText(find.widgetWithText(TextField, 'Değer'), '170');
    await t.pumpAndSettle();
    expect(find.textContaining('3 satırdan 1 satır kalacak'), findsOneWidget);
    await t.tap(find.text('Uygula'));
    await t.pumpAndSettle();
    expect(depo.veri, {'boy': [170], 'grup': ['A']});
    await t.tap(find.text('Geri al'));
    await t.pumpAndSettle();
    expect(depo.veri['boy'], [170, 165, 180]);
  });

  testWidgets('dönüştürme yeni sütun ekler; eksik veri doldurulur', (t) async {
    await ac(t, {'x': [1, 4, null]});
    await arac(t, 'Dönüştür / hesapla');
    expect(find.textContaining('İlk değerler'), findsOneWidget);
    await t.tap(find.text('Uygula'));
    await t.pumpAndSettle();
    expect(depo.veri.keys, ['x', 'ln(x)']);
    expect(depo.veri['ln(x)']![1], closeTo(1.3863, 1e-4));

    await arac(t, 'Eksik veri');
    await t.tap(find.text('Doldur'));
    await t.pumpAndSettle();
    expect(find.textContaining('2.5 ile doldurulacak'), findsOneWidget);
    await t.tap(find.text('Uygula'));
    await t.pumpAndSettle();
    expect(depo.veri['x'], [1, 4, 2.5]);
  });

  testWidgets('değişken türü ve aykırı değer', (t) async {
    await ac(t, {'kod': [1, 2, 1, 2, 1, 50]});
    await arac(t, 'Aykırı değerler');
    expect(find.textContaining('6. satır: 50'), findsOneWidget);
    await t.tap(find.text('Uygula'));
    await t.pumpAndSettle();
    expect(depo.veri['kod'], [1, 2, 1, 2, 1, null]);

    await arac(t, 'Değişken türü');
    expect(find.text('Dönüşüm: Sayısal → Kategorik'), findsOneWidget);
    await t.tap(find.text('Uygula'));
    await t.pumpAndSettle();
    expect(depo.veri['kod'], ['1', '2', '1', '2', '1', null]);
  });

  testWidgets('sütun düzenleme eksik değerleri silmez (satır hizası korunur)', (t) async {
    await ac(t, {'a': [1, null, 3], 'b': [4, 5, 6]});
    await t.tap(find.text('a'));
    await t.pumpAndSettle();
    expect(find.text('3 değer'), findsOneWidget);
    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(depo.veri['a'], [1, null, 3]);
  });

  testWidgets('analiz geçmişi kaydedilir, yeniden yüklenir ve açılır', (t) async {
    final veri = {'x': <dynamic>[1, 2, 3, 4]};
    await ac(t, veri, const AnalizGecmisiEkrani());
    expect(find.text('Henüz analiz yok'), findsOneWidget);
    final sonuc = hesapla('tanimlayici', veri, {'sutunlar': ['x']});
    await Tercihler.ornek.kullanildi('tanimlayici', 'Tanımlayıcı istatistikler', sonuc: sonuc);
    await Tercihler.ornek.yukle(); // kalıcı kayıttan geri gelmeli
    await t.pumpAndSettle();
    expect(Tercihler.ornek.gecmis, hasLength(1));
    await t.tap(find.text('Tanımlayıcı istatistikler'));
    await t.pumpAndSettle();
    expect(find.byType(SonucEkrani), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
