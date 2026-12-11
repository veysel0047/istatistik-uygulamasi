import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/ayarlar/ayarlar.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/grafik/grafik_cizimleri.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/moduller/grafik_studyosu/grafik_editoru.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final veri = <String, List<dynamic>>{
    'boy': [160, 165, 170, 172, 175, 178, 180, 185, 210],
    'kilo': [55, 60, 66, 68, 70, 74, 77, 82, 90],
  };
  Map<String, dynamic> tanim(String ad) => yerelKatalog.firstWhere((a) => a['ad'] == ad);

  Future<void> ac(WidgetTester t, String ad, {Size boyut = const Size(1080, 2400)}) async {
    t.view.physicalSize = boyut;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Ayarlar.ornek.yukle();
    VeriDeposu.ornek.uygula(veri);
    await t.pumpWidget(MaterialApp(theme: Tema.acik, home: GrafikEditoru(tanim: tanim(ad))));
    await t.pumpAndSettle();
  }

  testWidgets('saçılım: başlık, eksen adı önerisi, gösterge ve regresyon', (t) async {
    await ac(t, 'sacilim');
    expect(find.byType(LineChart), findsOneWidget);
    // Eksen adları seçilen sütunlardan önerilir
    expect(find.descendant(of: find.byType(GrafikCercevesi), matching: find.text('boy')), findsOneWidget);

    await t.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Boy ve kilo');
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byType(GrafikCercevesi), matching: find.text('Boy ve kilo')), findsOneWidget);

    await t.scrollUntilVisible(find.text('Gösterge'), 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await t.tap(find.text('Gösterge'));
    await t.pumpAndSettle();
    expect(find.text('Gözlemler'), findsOneWidget);
    expect(find.text('Regresyon doğrusu'), findsNWidgets(2)); // gösterge + anahtar

    await t.tap(find.widgetWithText(SwitchListTile, 'Regresyon doğrusu'));
    await t.pumpAndSettle();
    expect(find.text('Regresyon doğrusu'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('kutu: kutuya dokununca beş sayı özeti', (t) async {
    await ac(t, 'kutu');
    final cizim = find.descendant(of: find.byType(KutuGrafigi), matching: find.byType(CustomPaint)).first;
    await t.tap(cizim);
    await t.pumpAndSettle();
    expect(find.textContaining('boy: alt bıyık'), findsOneWidget);
    expect(find.textContaining('1 aykırı'), findsOneWidget);
  });

  testWidgets('histogram: kutu sayısı değişir; geniş ekranda yan yana düzen', (t) async {
    await ac(t, 'histogram', boyut: const Size(3000, 2400));
    expect(find.byType(BarChart), findsOneWidget);
    BarChartData data() => t.widget<BarChart>(find.byType(BarChart)).data;
    final once = data().barGroups.length;
    await t.drag(find.byType(Slider).first, const Offset(-200, 0));
    await t.pumpAndSettle();
    expect(data().barGroups.length, lessThan(once));
    expect(t.takeException(), isNull);
  });

  testWidgets('PNG istenen genişlikte üretilir', (t) async {
    final anahtar = GlobalKey();
    await t.pumpWidget(MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: anahtar,
          child: SizedBox(
            width: 400,
            height: 300,
            child: HistogramGrafigi(hesapla('histogram', veri, {'sutun': 'boy', 'kutu_sayisi': 5})),
          ),
        ),
      ),
    ));
    final png = (await t.runAsync(() => grafigiPngYap(anahtar, 1200)))!;
    expect(png.sublist(1, 4), 'PNG'.codeUnits);
    // IHDR: genişlik ve yükseklik 16. bayttan itibaren büyük uçlu 4'er bayt
    int oku(int i) => png[i] << 24 | png[i + 1] << 16 | png[i + 2] << 8 | png[i + 3];
    expect((oku(16), oku(20)), (1200, 900));
    expect(anahtar.currentContext!.findRenderObject(), isA<RenderRepaintBoundary>());
  });
}
