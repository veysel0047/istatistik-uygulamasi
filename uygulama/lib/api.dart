import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Sunucuyla konuşan küçük istemci.
class Api {
  /// Android emülatöründen bilgisayara 10.0.2.2 ile ulaşılır.
  /// Gerçek telefonda bilgisayarın Wi-Fi IP adresini yaz (ör. http://192.168.1.20:8000).
  /// Bulut derlemesinde --dart-define=SUNUCU_ADRESI=... ile bulut adresi verilir.
  static const _bulut = String.fromEnvironment('SUNUCU_ADRESI');
  static const varsayilanAdres =
      _bulut != '' ? _bulut : (kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000');
  static String adres = varsayilanAdres;

  static Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    adres = p.getString('sunucu') ?? varsayilanAdres;
  }

  static Future<void> kaydet(String yeni) async {
    adres = yeni.trim().replaceAll(RegExp(r'/+$'), '');
    final p = await SharedPreferences.getInstance();
    await p.setString('sunucu', adres);
  }

  static Uri _u(String yol) => Uri.parse('$adres$yol');

  static dynamic _coz(http.Response r) {
    final govde = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 400) {
      final mesaj = govde is Map && govde['detail'] != null ? govde['detail'].toString() : 'Hata ${r.statusCode}';
      throw ApiHatasi(mesaj);
    }
    return govde;
  }

  static Future<T> _dene<T>(Future<T> Function() fn) async {
    try {
      return await fn().timeout(const Duration(seconds: 30));
    } on ApiHatasi {
      rethrow;
    } catch (e) {
      throw ApiHatasi('Sunucuya ulaşılamadı ($adres). Sunucu açık mı, adres doğru mu?');
    }
  }

  static Future<List<Map<String, dynamic>>>? _katalog;

  /// Analiz listesi, uygulama açık kaldıkça bir kez çekilir. Hata olursa bir sonraki çağrı yeniden dener.
  static Future<List<Map<String, dynamic>>> katalog({bool yenile = false}) {
    if (yenile) _katalog = null;
    return _katalog ??= analizler()..catchError((Object _) {
      _katalog = null;
      return <Map<String, dynamic>>[];
    });
  }

  static Future<List<Map<String, dynamic>>> analizler() => _dene(() async {
        final r = await http.get(_u('/analizler'));
        return (_coz(r) as List).cast<Map<String, dynamic>>();
      });

  static Future<Map<String, dynamic>> analiz(
          String ad, Map<String, List<dynamic>> veri, Map<String, dynamic> parametreler) =>
      _dene(() async {
        final r = await http.post(_u('/analiz/$ad'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'veri': veri, 'parametreler': parametreler}));
        return (_coz(r) as Map<String, dynamic>)['sonuc'] as Map<String, dynamic>;
      });

  static Future<Map<String, List<dynamic>>> dosyaYukle(String ad, List<int> baytlar) => _dene(() async {
        final istek = http.MultipartRequest('POST', _u('/dosya'))
          ..files.add(http.MultipartFile.fromBytes('dosya', baytlar, filename: ad));
        final r = await http.Response.fromStream(await istek.send());
        final veri = (_coz(r) as Map<String, dynamic>)['veri'] as Map<String, dynamic>;
        return veri.map((k, v) => MapEntry(k, (v as List).toList()));
      });
}

class ApiHatasi implements Exception {
  final String mesaj;
  ApiHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}
