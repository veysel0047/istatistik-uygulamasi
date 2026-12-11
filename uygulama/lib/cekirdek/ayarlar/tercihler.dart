import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Son çalıştırılan bir analiz. Başlık da saklanır: ana sayfa sunucuya sormadan gösterebilsin.
typedef SonKullanim = ({String ad, String baslik, DateTime zaman});

/// Çalıştırılmış bir analizin sonucu; veri sonradan değişse de sonuç olduğu gibi yeniden açılır.
/// [rapor]: analiz anında üretilen APA metni ve tablosu (`ApaRaporu.toJson`); eski kayıtlarda yok.
typedef GecmisKaydi = ({String ad, String baslik, DateTime zaman, Map<String, dynamic> sonuc, Map<String, dynamic>? rapor});

/// Kullanıcının kalıcı tercihleri: favoriler, son kullanılanlar, ana sayfa modül düzeni.
class Tercihler extends ChangeNotifier {
  Tercihler._();
  static final ornek = Tercihler._();

  static const _azamiSon = 8;
  static const azamiGecmis = 30;

  /// Favori analizlerin adı → başlığı.
  final Map<String, String> favoriler = {};
  final List<SonKullanim> sonKullanilanlar = [];
  final List<GecmisKaydi> gecmis = [];

  /// Kullanıcının sıraladığı modül kimlikleri; boşsa kayıt sırası geçerli.
  final List<String> modulSirasi = [];
  final Set<String> gizliModuller = {};
  final Set<String> sabitModuller = {};

  /// Akademi'de tamamlandı olarak işaretlenen derslerin kimlikleri.
  final Set<String> tamamlananDersler = {};

  Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    favoriler
      ..clear()
      ..addAll((jsonDecode(p.getString('favoriler') ?? '{}') as Map).cast<String, String>());
    sonKullanilanlar
      ..clear()
      ..addAll([
        for (final e in jsonDecode(p.getString('son_kullanilanlar') ?? '[]') as List)
          (ad: e['ad'] as String, baslik: e['baslik'] as String, zaman: DateTime.parse(e['zaman'] as String)),
      ]);
    gecmis.clear();
    try {
      gecmis.addAll([
        for (final e in jsonDecode(p.getString('analiz_gecmisi') ?? '[]') as List)
          (
            ad: e['ad'] as String,
            baslik: e['baslik'] as String,
            zaman: DateTime.parse(e['zaman'] as String),
            sonuc: e['sonuc'] as Map<String, dynamic>,
            rapor: e['rapor'] as Map<String, dynamic>?,
          ),
      ]);
    } catch (_) {
      // Bozuk geçmiş kaydı uygulamayı açılmaz hâle getirmesin.
    }
    modulSirasi
      ..clear()
      ..addAll(p.getStringList('modul_sirasi') ?? []);
    gizliModuller
      ..clear()
      ..addAll(p.getStringList('modul_gizli') ?? []);
    sabitModuller
      ..clear()
      ..addAll(p.getStringList('modul_sabit') ?? []);
    tamamlananDersler
      ..clear()
      ..addAll(p.getStringList('tamamlanan_dersler') ?? []);
    notifyListeners();
  }

  Future<void> _kaydet() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('favoriler', jsonEncode(favoriler));
    await p.setString('son_kullanilanlar', jsonEncode([
      for (final s in sonKullanilanlar) {'ad': s.ad, 'baslik': s.baslik, 'zaman': s.zaman.toIso8601String()},
    ]));
    await p.setString('analiz_gecmisi', jsonEncode([
      for (final g in gecmis)
        {'ad': g.ad, 'baslik': g.baslik, 'zaman': g.zaman.toIso8601String(), 'sonuc': g.sonuc, 'rapor': ?g.rapor},
    ]));
    await p.setStringList('modul_sirasi', modulSirasi);
    await p.setStringList('modul_gizli', gizliModuller.toList());
    await p.setStringList('modul_sabit', sabitModuller.toList());
    await p.setStringList('tamamlanan_dersler', tamamlananDersler.toList());
  }

  Future<void> dersDegistir(String kimlik) {
    if (!tamamlananDersler.remove(kimlik)) tamamlananDersler.add(kimlik);
    return _kaydet();
  }

  bool favoriMi(String ad) => favoriler.containsKey(ad);

  Future<void> favoriDegistir(String ad, String baslik) {
    if (favoriler.remove(ad) == null) favoriler[ad] = baslik;
    return _kaydet();
  }

  /// [sonuc] verilirse analiz geçmişine de eklenir (en yeni başta, en çok [azamiGecmis] kayıt).
  Future<void> kullanildi(String ad, String baslik,
      {DateTime? zaman, Map<String, dynamic>? sonuc, Map<String, dynamic>? rapor}) {
    zaman ??= DateTime.now();
    sonKullanilanlar
      ..removeWhere((s) => s.ad == ad)
      ..insert(0, (ad: ad, baslik: baslik, zaman: zaman));
    if (sonKullanilanlar.length > _azamiSon) sonKullanilanlar.removeRange(_azamiSon, sonKullanilanlar.length);
    if (sonuc != null) {
      // JSON'a yazılamayan (NaN gibi) bir sonuç tüm geçmişin kaydını bozmasın; o kayıt atlanır.
      try {
        gecmis.insert(0, (
          ad: ad,
          baslik: baslik,
          zaman: zaman,
          sonuc: jsonDecode(jsonEncode(sonuc)) as Map<String, dynamic>,
          rapor: rapor,
        ));
        if (gecmis.length > azamiGecmis) gecmis.removeRange(azamiGecmis, gecmis.length);
      } on JsonUnsupportedObjectError {
        // atla
      }
    }
    return _kaydet();
  }

  Future<void> gecmisiSil([GecmisKaydi? kayit]) {
    kayit == null ? gecmis.clear() : gecmis.remove(kayit);
    return _kaydet();
  }

  /// [tumu]: kayıttaki modül kimlikleri. Kullanıcı sırası önce, sonradan eklenen modüller sonda.
  List<String> sirala(List<String> tumu) =>
      [...modulSirasi.where(tumu.contains), ...tumu.where((k) => !modulSirasi.contains(k))];

  Future<void> moduluDuzenle({required List<String> sira, required Set<String> gizli, required Set<String> sabit}) {
    modulSirasi
      ..clear()
      ..addAll(sira);
    gizliModuller
      ..clear()
      ..addAll(gizli);
    sabitModuller
      ..clear()
      ..addAll(sabit.difference(gizli));
    return _kaydet();
  }
}
