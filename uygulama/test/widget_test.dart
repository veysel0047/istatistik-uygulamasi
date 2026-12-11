import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/elle_giris_ekrani.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:istatistik_app/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Kabuk.sekme.value = Sekme.anaSayfa.index;
    VeriDeposu.ornek.temizle();
  });

  test('elle girilen değerler ayrıştırılır', () {
    expect(ayristir('1,5; 2\n3 E'), [1.5, 2, 3, 'E']);
  });

  testWidgets('elle giriş: tek tek, toplu, düzenleme ve kaydetme', (t) async {
    await t.pumpWidget(const IstatistikApp());
    await t.tap(find.text('Veri'));
    await t.pumpAndSettle();
    expect(find.textContaining('Henüz veri yok'), findsOneWidget);
    expect(find.text('Analiz yap'), findsNothing);

    await t.tap(find.text('Elle gir'));
    await t.pumpAndSettle();
    expect(find.text('Yeni sütun'), findsOneWidget);

    // Adsız kaydetme engellenir
    await t.tap(find.text('Kaydet'));
    await t.pump();
    expect(find.text('Sütun adı gerekli'), findsOneWidget);

    await t.enterText(find.byType(TextField).at(0), 'boy');
    // Tek tek ekleme (Enter)
    for (final v in ['170', '165,5']) {
      await t.enterText(find.byType(TextField).at(1), v);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
    }
    expect(find.text('165.5'), findsOneWidget);
    expect(find.text('2 değer'), findsOneWidget);

    // Toplu ekleme
    await t.tap(find.text('Toplu'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), '180; 175');
    await t.tap(find.text('Değerleri ekle'));
    await t.pumpAndSettle();
    expect(find.text('4 değer'), findsOneWidget);
    expect(find.text('172.63'), findsOneWidget); // canlı ortalama

    // Bir değeri düzenle
    await t.tap(find.descendant(of: find.byType(Wrap), matching: find.text('180')));
    await t.pump();
    await t.enterText(find.byType(TextField).at(1), '181');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(find.text('181'), findsWidgets);
    expect(find.text('4 değer'), findsOneWidget);

    await t.tap(find.text('Kaydet'));
    await t.pumpAndSettle();
    expect(find.text('boy'), findsOneWidget);
    expect(find.text('Analiz yap'), findsOneWidget);
    expect(VeriDeposu.ornek.veri['boy'], [170, 165.5, 181, 175]);
  });
}
