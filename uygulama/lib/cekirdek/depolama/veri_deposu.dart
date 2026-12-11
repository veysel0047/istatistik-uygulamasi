import 'package:material_ui/material_ui.dart';

/// Uygulamadaki tek veri seti: sütun adı → değerler. Veri ve Analiz sekmeleri bunu paylaşır.
// shortcut: yalnız bellekte; uygulama kapanınca silinir. Aşama 4c'de cihaza kaydedilecek.
class VeriDeposu extends ChangeNotifier {
  VeriDeposu._();
  static final ornek = VeriDeposu._();

  final Map<String, List<dynamic>> _veri = {};

  Map<String, List<dynamic>> get veri => Map.unmodifiable(_veri);
  bool get bos => _veri.isEmpty;

  void ekle(Map<String, List<dynamic>> yeni) {
    _veri.addAll(yeni);
    notifyListeners();
  }

  /// [eskiAd] verilirse ve [ad]'dan farklıysa sütun yeniden adlandırılır.
  void sutunYaz(String ad, List<dynamic> degerler, {String? eskiAd}) {
    if (eskiAd != null && eskiAd != ad) _veri.remove(eskiAd);
    _veri[ad] = degerler;
    notifyListeners();
  }

  void sil(String ad) {
    _veri.remove(ad);
    notifyListeners();
  }

  void temizle() {
    _veri.clear();
    notifyListeners();
  }
}
