import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../hesap/arka_plan.dart';

/// Uygulamadaki tek veri seti: sütun adı → değerler. Veri ve Analiz sekmeleri bunu paylaşır.
/// Her değişiklik cihaza kaydedilir; uygulama yeniden açılınca geri gelir.
/// Telefonda uygulama klasöründe `veri.json` dosyasına (100 000 satır da sığar), web'de tarayıcı
/// deposuna (SharedPreferences; tarayıcı ~5 MB'tan büyüğünü reddeder, o zaman [kayitHatasi] dolar).
class VeriDeposu extends ChangeNotifier {
  VeriDeposu._();
  static final ornek = VeriDeposu._();

  static const _anahtar = 'veri';

  /// Kayıt klasörü; null ise tarayıcı deposu kullanılır. Testlerde geçici klasör verilebilir.
  static Future<String?> Function() klasor = () async => kIsWeb ? null : (await getApplicationSupportDirectory()).path;

  Map<String, List<dynamic>> _veri = {};

  /// Son kayıt başarısızsa kullanıcıya gösterilecek açıklama.
  String? kayitHatasi;

  Map<String, List<dynamic>> get veri => Map.unmodifiable(_veri);
  bool get bos => _veri.isEmpty;

  Future<File?> _dosya() async {
    try {
      final k = await klasor();
      return k == null ? null : File('$k/veri.json');
    } catch (_) {
      return null; // klasör alınamazsa (ör. eklentisiz test ortamı) tarayıcı deposuna düşülür
    }
  }

  Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    final dosya = await _dosya();
    // Eski sürümler veriyi SharedPreferences'a yazıyordu: dosya yoksa oradan okunur (taşıma).
    final ham = dosya != null && await dosya.exists() ? await dosya.readAsString() : p.getString(_anahtar);
    _veri = {};
    if (ham != null) {
      try {
        final m = ham.length > 1 << 20 ? await compute(jsonDecode, ham) : jsonDecode(ham);
        _veri = (m as Map<String, dynamic>).map((k, v) => MapEntry(k, v as List<dynamic>));
      } on FormatException {
        // Bozuk kayıt uygulamayı açılmaz hâle getirmesin; boş veriyle başla.
      }
    }
    notifyListeners();
  }

  Future<void>? _kayit;
  var _bekleyen = false;

  /// Bekleyenler dahil bütün kayıtlar bitince tamamlanır (yedek alma, testler).
  Future<void> get kaydedildi async {
    while (_kayit != null) {
      await _kayit;
    }
  }

  void _degisti() {
    notifyListeners();
    // Kayıt sürerken gelen değişiklikler birleştirilir: bitince son hâl bir kez daha yazılır.
    if (_kayit != null) {
      _bekleyen = true;
      return;
    }
    _kayit = _kaydet().whenComplete(() {
      _kayit = null;
      if (_bekleyen) {
        _bekleyen = false;
        _degisti();
      }
    });
  }

  Future<void> _kaydet() async {
    final kopya = Map.of(_veri);
    final hata = kayitHatasi;
    try {
      final json = satirSayisi(kopya) > buyukVeriEsigi ? await compute(jsonEncode, kopya) : jsonEncode(kopya);
      final p = await SharedPreferences.getInstance();
      final dosya = await _dosya();
      if (dosya == null) {
        if (!await p.setString(_anahtar, json)) throw StateError('setString');
      } else {
        await dosya.writeAsString(json, flush: true);
        await p.remove(_anahtar);
      }
      kayitHatasi = null;
    } catch (_) {
      kayitHatasi = 'Veri bu cihaza kaydedilemedi (tarayıcının depolama sınırı aşılmış olabilir). '
          'Uygulama açıkken kullanabilirsin; kapatınca kaybolur.';
    }
    if (hata != kayitHatasi) notifyListeners();
  }

  void ekle(Map<String, List<dynamic>> yeni) {
    _veri.addAll(yeni);
    _degisti();
  }

  /// [eskiAd] verilirse ve [ad]'dan farklıysa sütun yeniden adlandırılır.
  void sutunYaz(String ad, List<dynamic> degerler, {String? eskiAd}) {
    if (eskiAd != null && eskiAd != ad) _veri.remove(eskiAd);
    _veri[ad] = degerler;
    _degisti();
  }

  /// Silme işlemleri, "Geri al" için silinmeden önceki hâli döner.
  Map<String, List<dynamic>> sil(String ad) {
    final once = Map.of(_veri);
    _veri.remove(ad);
    _degisti();
    return once;
  }

  Map<String, List<dynamic>> temizle() {
    final once = Map.of(_veri);
    _veri.clear();
    _degisti();
    return once;
  }

  /// Veri araçlarının sonucunu yazar; "Geri al" için önceki hâli döner.
  Map<String, List<dynamic>> uygula(Map<String, List<dynamic>> yeni) {
    final once = Map.of(_veri);
    _veri = Map.of(yeni);
    _degisti();
    return once;
  }

  /// Silme öncesi hâle (sütun sırası dahil) döner.
  void geriYukle(Map<String, List<dynamic>> once) {
    _veri = Map.of(once);
    _degisti();
  }
}
