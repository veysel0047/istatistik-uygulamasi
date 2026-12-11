import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tasarim/tokenlar.dart';

/// Yöntem ekranlarında ne kadar ayrıntı gösterileceğini belirler.
enum KullaniciModu {
  baslangic('Başlangıç'),
  orta('Orta'),
  ileri('İleri'),
  akademik('Akademik');

  final String ad;
  const KullaniciModu(this.ad);
}

enum ModulGorunumu { kart, liste }

/// Seçilebilir vurgu renkleri; ilki uygulamanın marka rengi.
const vurguRenkleri = <(String, Color)>[
  ('Mor', Renkler.birincil),
  ('Turkuaz', Color(0xFF0D9488)),
  ('Mavi', Color(0xFF2563EB)),
  ('Gül', Color(0xFFE11D48)),
  ('Turuncu', Color(0xFFEA580C)),
  ('Yeşil', Color(0xFF16A34A)),
];

const yaziOlcekleri = [0.85, 1.0, 1.15, 1.3];

/// Kişiselleştirme ayarları; her değişiklik cihaza kaydedilir.
class Ayarlar extends ChangeNotifier {
  Ayarlar._();
  static final ornek = Ayarlar._();

  Color vurgu = Renkler.birincil;
  double yaziOlcegi = 1;
  bool animasyonAzalt = false;
  ModulGorunumu modulGorunumu = ModulGorunumu.kart;
  KullaniciModu mod = KullaniciModu.orta;

  /// Hipotez testlerinin varsayılan anlamlılık düzeyi; güven düzeyi 1 − α.
  double alfa = 0.05;
  int ondalik = 4;
  int histogramKutu = 10;
  bool regresyonCizgisi = true;

  Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    final varsayilan = Ayarlar._();
    vurgu = Color(p.getInt('ayar_vurgu') ?? varsayilan.vurgu.toARGB32());
    yaziOlcegi = p.getDouble('ayar_yazi') ?? varsayilan.yaziOlcegi;
    animasyonAzalt = p.getBool('ayar_animasyon_azalt') ?? varsayilan.animasyonAzalt;
    modulGorunumu = _enum(ModulGorunumu.values, p.getInt('ayar_modul_gorunumu')) ?? varsayilan.modulGorunumu;
    mod = _enum(KullaniciModu.values, p.getInt('ayar_mod')) ?? varsayilan.mod;
    alfa = p.getDouble('ayar_alfa') ?? varsayilan.alfa;
    ondalik = p.getInt('ayar_ondalik') ?? varsayilan.ondalik;
    histogramKutu = p.getInt('ayar_histogram_kutu') ?? varsayilan.histogramKutu;
    regresyonCizgisi = p.getBool('ayar_regresyon_cizgisi') ?? varsayilan.regresyonCizgisi;
    notifyListeners();
  }

  /// Bozuk ya da eski bir kayıttaki geçersiz sıra numarası varsayılana düşer.
  static T? _enum<T>(List<T> degerler, int? i) => i != null && i >= 0 && i < degerler.length ? degerler[i] : null;

  /// Ayarı değiştirir, arayüzü yeniler ve kaydeder: `Ayarlar.ornek.guncelle((a) => a.ondalik = 3)`.
  Future<void> guncelle(void Function(Ayarlar a) degisiklik) async {
    degisiklik(this);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt('ayar_vurgu', vurgu.toARGB32());
    await p.setDouble('ayar_yazi', yaziOlcegi);
    await p.setBool('ayar_animasyon_azalt', animasyonAzalt);
    await p.setInt('ayar_modul_gorunumu', modulGorunumu.index);
    await p.setInt('ayar_mod', mod.index);
    await p.setDouble('ayar_alfa', alfa);
    await p.setInt('ayar_ondalik', ondalik);
    await p.setInt('ayar_histogram_kutu', histogramKutu);
    await p.setBool('ayar_regresyon_cizgisi', regresyonCizgisi);
  }

  /// Görünüm ve hesap ayarlarını ilk hâline döndürür (veri ve favoriler etkilenmez).
  Future<void> sifirla() => guncelle((a) {
        final v = Ayarlar._();
        a
          ..vurgu = v.vurgu
          ..yaziOlcegi = v.yaziOlcegi
          ..animasyonAzalt = v.animasyonAzalt
          ..modulGorunumu = v.modulGorunumu
          ..mod = v.mod
          ..alfa = v.alfa
          ..ondalik = v.ondalik
          ..histogramKutu = v.histogramKutu
          ..regresyonCizgisi = v.regresyonCizgisi;
      });
}
