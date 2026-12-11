import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uygulamadaki tek veri seti: sütun adı → değerler. Veri ve Analiz sekmeleri bunu paylaşır.
/// Her değişiklik cihaza kaydedilir; uygulama yeniden açılınca geri gelir.
// shortcut: SharedPreferences'ta tek JSON; web'de ~5 MB sınırı var. SPSS/Excel ile binlerce
// satırlık veri yüklenmeye başlanırsa dosyaya kaydetmeye (path_provider) geçilmeli.
class VeriDeposu extends ChangeNotifier {
  VeriDeposu._();
  static final ornek = VeriDeposu._();

  static const _anahtar = 'veri';
  Map<String, List<dynamic>> _veri = {};

  Map<String, List<dynamic>> get veri => Map.unmodifiable(_veri);
  bool get bos => _veri.isEmpty;

  Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    final ham = p.getString(_anahtar);
    _veri = {};
    if (ham != null) {
      try {
        _veri = (jsonDecode(ham) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as List<dynamic>));
      } on FormatException {
        // Bozuk kayıt uygulamayı açılmaz hâle getirmesin; boş veriyle başla.
      }
    }
    notifyListeners();
  }

  void _degisti() {
    notifyListeners();
    final kopya = jsonEncode(_veri);
    SharedPreferences.getInstance().then((p) => p.setString(_anahtar, kopya));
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
