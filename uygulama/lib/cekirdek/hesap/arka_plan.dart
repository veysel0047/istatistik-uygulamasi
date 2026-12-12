import 'package:flutter/foundation.dart';

/// Bu kadar satırdan büyük veride ağır hesaplar ayrı isolate'te yapılır; arayüz donmaz.
const buyukVeriEsigi = 20000;

int satirSayisi(Map<String, List<dynamic>> veri) => veri.values.fold(0, (m, l) => l.length > m ? l.length : m);

/// Büyük veride [gorev]'i ayrı isolate'te (compute), küçük veride doğrudan çalıştırır: isolate'e veri
/// kopyalamak küçük veride hesaptan pahalıdır. Web'de compute zaten ana iş parçacığında çalışır.
/// [gorev] üst düzey ya da statik bir fonksiyon olmalı; fırlattığı hata aynen döner.
Future<R> arkaPlanda<M, R>(ComputeCallback<M, R> gorev, M mesaj, {required int satir}) =>
    satir > buyukVeriEsigi ? compute(gorev, mesaj) : Future.sync(() => gorev(mesaj));
