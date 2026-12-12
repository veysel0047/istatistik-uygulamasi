import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/hesap/arka_plan.dart';
import 'package:istatistik_app/cekirdek/hesap/makine_ogrenmesi.dart';

Map<String, dynamic> _tTek(Map<String, List<dynamic>> v) => hesapla('t_tek', v, {'sutun': 'a', 'mu': 5});
KOrtalamalarSonuc _kume(Map<String, List<dynamic>> v) => kOrtalamalar(v, ['a', 'b'], 3);

void main() {
  final r = math.Random(3);
  const n = buyukVeriEsigi + 5000;
  final buyuk = Map<String, List<dynamic>>.unmodifiable({
    'a': [for (var i = 0; i < n; i++) r.nextDouble() * 10],
    'b': [for (var i = 0; i < n; i++) (i % 3) * 4 + r.nextDouble()],
    'metin': [for (var i = 0; i < n; i++) 'x'],
  });

  test('büyük veride isolate sonucu doğrudan hesapla aynı; hata aynen döner', () async {
    expect(satirSayisi(buyuk), n);
    expect(await arkaPlanda(_tTek, buyuk, satir: n), _tTek(buyuk));
    final k = await arkaPlanda(_kume, buyuk, satir: n);
    expect(k.etiketler, _kume(buyuk).etiketler);
    expect(
      () => arkaPlanda((Map<String, List<dynamic>> v) => hesapla('t_tek', v, {'sutun': 'metin', 'mu': 0}), buyuk, satir: n),
      throwsA(isA<AnalizHatasi>()),
    );
  });

  test('100 000 satırda hesaplar makul sürede', () {
    const m = 100000;
    final v = {
      'a': [for (var i = 0; i < m; i++) r.nextDouble()],
      'b': [for (var i = 0; i < m; i++) r.nextDouble()],
      'y': [for (var i = 0; i < m; i++) r.nextInt(2)],
    };
    final s = Stopwatch()..start();
    for (final ad in ['tanimlayici', 'korelasyon', 'regresyon']) {
      hesapla(ad, v, {'sutunlar': ['a', 'b'], 'x': ad == 'regresyon' ? ['b'] : 'a', 'y': ad == 'regresyon' ? 'a' : 'b', 'yontem': 'pearson'});
    }
    kOrtalamalar(v, ['a', 'b'], 4);
    dirsek(v, ['a', 'b']);
    kararAgaci(v, 'y', ['a', 'b']);
    lojistikRegresyon(v, 'y', ['a', 'b']);
    pca(v, ['a', 'b']);
    // Hata ayıklama (JIT) kipinde ölçülür; derlenmiş uygulama daha hızlıdır. Sınır geriye gidişi yakalamak için.
    expect(s.elapsedMilliseconds, lessThan(15000));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
