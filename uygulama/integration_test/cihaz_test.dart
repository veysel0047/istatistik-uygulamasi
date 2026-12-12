import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/depolama/yedek.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/hesap/arka_plan.dart';
import 'package:istatistik_app/cekirdek/hesap/makine_ogrenmesi.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gerçek cihazda: veri uygulama klasöründeki dosyaya yazılır, yeniden açılınca okunur,
/// yedeğe girer; 100 000 satırda hesaplar isolate'te çalışır.
/// Çalıştırma: `flutter test integration_test -d CIHAZ_KIMLIGI`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const n = 100000;
  final r = math.Random(3);
  final buyuk = <String, List<dynamic>>{
    'x': [for (var i = 0; i < n; i++) r.nextDouble() * 100],
    'y': [for (var i = 0; i < n; i++) r.nextDouble() * 50],
    'grup': [for (var i = 0; i < n; i++) 'G${i % 3}'],
  };

  test('veri dosyaya yazılır, yeniden yüklenir, yedeğe girer', () async {
    final klasor = await VeriDeposu.klasor();
    expect(klasor, isNotNull, reason: 'telefonda uygulama klasörü olmalı');
    final dosya = File('$klasor/veri.json');
    final d = VeriDeposu.ornek;
    d.uygula(buyuk);
    final s = Stopwatch()..start();
    await d.kaydedildi;
    // ignore: avoid_print
    print('KAYIT 100k: ${s.elapsedMilliseconds} ms, ${dosya.lengthSync() ~/ 1024} KB');
    expect(d.kayitHatasi, isNull);
    expect(dosya.existsSync(), isTrue);
    expect((await SharedPreferences.getInstance()).containsKey('veri'), isFalse);

    s.reset();
    await d.yukle();
    // ignore: avoid_print
    print('YUKLE 100k: ${s.elapsedMilliseconds} ms');
    expect(d.veri['x'], hasLength(n));
    expect(d.veri['grup']![4], 'G1');

    final yedek = await yedekOlustur();
    d.temizle();
    await d.kaydedildi;
    await yedektenYukle(yedek);
    expect(d.veri['y'], hasLength(n));
    expect((jsonDecode(dosya.readAsStringSync()) as Map)['x'], hasLength(n));
  });

  test('100 000 satır: analizler ve k-ortalamalar isolate te', () async {
    for (final (ad, p) in [
      ('tanimlayici', {'sutunlar': ['x', 'y']}),
      ('korelasyon', {'x': 'x', 'y': 'y'}),
      ('regresyon', {'y': 'y', 'x': ['x']}),
    ]) {
      final s = Stopwatch()..start();
      final sonuc = await arkaPlanda(_analiz, (ad, buyuk, p), satir: n);
      // ignore: avoid_print
      print('ANALIZ $ad: ${s.elapsedMilliseconds} ms');
      expect(sonuc, isNotEmpty);
    }
    final s = Stopwatch()..start();
    final k = await arkaPlanda(_kOrt, buyuk, satir: n);
    // ignore: avoid_print
    print('KORT 100k: ${s.elapsedMilliseconds} ms');
    expect(k.etiketler, hasLength(n));
  });
}

Map<String, dynamic> _analiz((String, Map<String, List<dynamic>>, Map<String, dynamic>) m) => hesapla(m.$1, m.$2, m.$3);
KOrtalamalarSonuc _kOrt(Map<String, List<dynamic>> v) => kOrtalamalar(v, ['x', 'y'], 3);
