import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../api.dart';
import '../ayarlar/ayarlar.dart';
import '../ayarlar/tercihler.dart';
import '../tasarim/tema.dart';
import 'veri_deposu.dart';

class YedekHatasi implements Exception {
  final String mesaj;
  const YedekHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}

const _imza = 'istatistik-yedek';

/// Cihazda kayıtlı her şeyi (veri, ayarlar, favoriler, son kullanılanlar, modül düzeni) tek JSON'a yazar.
Future<String> yedekOlustur() async {
  await VeriDeposu.ornek.kaydedildi;
  final p = await SharedPreferences.getInstance();
  return const JsonEncoder.withIndent(' ').convert({
    'tur': _imza,
    'surum': 1,
    'tarih': DateTime.now().toIso8601String(),
    // Veri telefonda dosyada durur; yedekte eski sürümlerdeki gibi 'veri' anahtarında JSON metni.
    'kayitlar': {for (final k in p.getKeys()) if (k != 'veri') k: p.get(k), 'veri': jsonEncode(VeriDeposu.ornek.veri)},
  });
}

/// Yedekteki kayıtlarla mevcut olanların yerini alır ve uygulamayı yeni durumla yeniler.
/// Dosya geçersizse hiçbir şeye dokunmadan [YedekHatasi] verir.
Future<void> yedektenYukle(String metin) async {
  final Map<String, dynamic> kayitlar;
  final Map<String, List<dynamic>> veri;
  try {
    final kok = jsonDecode(metin) as Map<String, dynamic>;
    if (kok['tur'] != _imza) throw const FormatException();
    kayitlar = kok['kayitlar'] as Map<String, dynamic>;
    final ham = kayitlar.remove('veri');
    veri = ham == null ? {} : (jsonDecode(ham as String) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as List<dynamic>));
    // Yazmaya başlamadan önce her değer kontrol edilir; yarıda kalan geri yükleme olmasın.
    for (final v in kayitlar.values) {
      if (v is! String && v is! bool && v is! num && !(v is List && v.every((e) => e is String))) {
        throw const FormatException();
      }
    }
  } catch (_) {
    throw const YedekHatasi('Bu dosya bu uygulamanın yedeği değil');
  }
  final p = await SharedPreferences.getInstance();
  await p.clear();
  for (final MapEntry(:key, :value) in kayitlar.entries) {
    switch (value) {
      case String v:
        await p.setString(key, v);
      case bool v:
        await p.setBool(key, v);
      case int v:
        await p.setInt(key, v);
      case double v:
        await p.setDouble(key, v);
      case List v:
        await p.setStringList(key, v.cast<String>());
    }
  }
  await Api.yukle();
  await Tema.yukle();
  await Ayarlar.ornek.yukle();
  await Tercihler.ornek.yukle();
  VeriDeposu.ornek.uygula(veri);
  await VeriDeposu.ornek.kaydedildi;
}
