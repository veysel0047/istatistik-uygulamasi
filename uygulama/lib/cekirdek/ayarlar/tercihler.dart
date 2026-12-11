import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Son çalıştırılan bir analiz. Başlık da saklanır: ana sayfa sunucuya sormadan gösterebilsin.
typedef SonKullanim = ({String ad, String baslik, DateTime zaman});

/// Kullanıcının kalıcı tercihleri: favoriler, son kullanılanlar, ana sayfa modül düzeni.
class Tercihler extends ChangeNotifier {
  Tercihler._();
  static final ornek = Tercihler._();

  static const _azamiSon = 8;

  /// Favori analizlerin adı → başlığı.
  final Map<String, String> favoriler = {};
  final List<SonKullanim> sonKullanilanlar = [];

  /// Kullanıcının sıraladığı modül kimlikleri; boşsa kayıt sırası geçerli.
  final List<String> modulSirasi = [];
  final Set<String> gizliModuller = {};
  final Set<String> sabitModuller = {};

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
    modulSirasi
      ..clear()
      ..addAll(p.getStringList('modul_sirasi') ?? []);
    gizliModuller
      ..clear()
      ..addAll(p.getStringList('modul_gizli') ?? []);
    sabitModuller
      ..clear()
      ..addAll(p.getStringList('modul_sabit') ?? []);
    notifyListeners();
  }

  Future<void> _kaydet() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('favoriler', jsonEncode(favoriler));
    await p.setString('son_kullanilanlar', jsonEncode([
      for (final s in sonKullanilanlar) {'ad': s.ad, 'baslik': s.baslik, 'zaman': s.zaman.toIso8601String()},
    ]));
    await p.setStringList('modul_sirasi', modulSirasi);
    await p.setStringList('modul_gizli', gizliModuller.toList());
    await p.setStringList('modul_sabit', sabitModuller.toList());
  }

  bool favoriMi(String ad) => favoriler.containsKey(ad);

  Future<void> favoriDegistir(String ad, String baslik) {
    if (favoriler.remove(ad) == null) favoriler[ad] = baslik;
    return _kaydet();
  }

  Future<void> kullanildi(String ad, String baslik, [DateTime? zaman]) {
    sonKullanilanlar
      ..removeWhere((s) => s.ad == ad)
      ..insert(0, (ad: ad, baslik: baslik, zaman: zaman ?? DateTime.now()));
    if (sonKullanilanlar.length > _azamiSon) sonKullanilanlar.removeRange(_azamiSon, sonKullanilanlar.length);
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
