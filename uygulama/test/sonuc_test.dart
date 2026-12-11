import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/sonuc_ekrani.dart';

/// Sunucunun gerçek yanıt biçimleriyle sonuç ekranı hatasız çizilmeli.
Future<void> ciz(WidgetTester t, Map<String, dynamic> sonuc) async {
  await t.pumpWidget(MaterialApp(home: SonucEkrani(baslik: 'Test', sonuc: sonuc)));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

void main() {
  testWidgets('histogram', (t) async {
    await ciz(t, {
      'grafik': 'histogram',
      'sayilar': [1, 3, 4, 2],
      'sinirlar': [55.0, 63.75, 72.5, 81.25, 90.0],
    });
    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('kutu grafiği (aykırı değerli)', (t) async {
    await ciz(t, {
      'grafik': 'kutu',
      'kutular': [
        {'sutun': 'kilo', 'alt_biyik': 55.0, 'q1': 64.0, 'medyan': 71.0, 'q3': 80.0, 'ust_biyik': 90.0, 'aykirilar': [140.0]},
      ],
    });
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('saçılım', (t) async {
    await ciz(t, {
      'grafik': 'sacilim',
      'noktalar': [[170, 70], [165, 60], [180, 82]],
      'egim': 1.4,
      'kesisim': -168.0,
    });
    expect(find.byType(LineChart), findsOneWidget);
  });

  testWidgets('regresyon tablosu ve küçük p değeri', (t) async {
    await ciz(t, {
      'katsayilar': [
        {'degisken': 'const', 'katsayi': -168.1, 'std_hata': 5.2, 't': -32.3, 'p': 1.2e-8},
        {'degisken': 'boy', 'katsayi': 1.39, 'std_hata': 0.03, 't': 46.1, 'p': 6.0e-10},
      ],
      'r2': 0.9967,
      'n': 9,
    });
    expect(find.text('Sabit'), findsOneWidget);
    expect(find.text('6.000e-10'), findsOneWidget);
  });
}
