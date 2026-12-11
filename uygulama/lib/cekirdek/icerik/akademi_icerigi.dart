import 'dart:convert';

import 'package:flutter/services.dart';

/// Bir derse ya da terime bağlı başka bir sayfa: yöntem sayfası, simülasyon deneyi ya da modül.
typedef Baglanti = ({String tur, String ad});

class Ders {
  final String kimlik, baslik, duzey, ozet;
  final int sure;
  final List<({String baslik, String metin, String? tex})> bolumler;
  final List<Soru> sorular;
  final List<Baglanti> ilgili;

  Ders.fromJson(Map<String, dynamic> j)
      : kimlik = j['kimlik'] as String,
        baslik = j['baslik'] as String,
        duzey = j['duzey'] as String,
        ozet = j['ozet'] as String,
        sure = j['sure'] as int,
        bolumler = [
          for (final b in j['bolumler'] as List)
            (baslik: b['baslik'] as String, metin: b['metin'] as String, tex: b['tex'] as String?),
        ],
        sorular = [for (final s in j['sorular'] as List) Soru.fromJson(s as Map<String, dynamic>)],
        ilgili = [for (final b in (j['ilgili'] as List?) ?? const []) (tur: b['tur'] as String, ad: b['ad'] as String)];
}

class Soru {
  final String soru, aciklama;
  final List<String> secenekler;
  final int dogru;
  Soru.fromJson(Map<String, dynamic> j)
      : soru = j['soru'] as String,
        aciklama = j['aciklama'] as String,
        secenekler = (j['secenekler'] as List).cast<String>(),
        dogru = j['dogru'] as int;
}

class Terim {
  final String terim, ingilizce, tanim;
  final String? tex, ders, yontem;
  Terim.fromJson(Map<String, dynamic> j)
      : terim = j['terim'] as String,
        ingilizce = j['ingilizce'] as String,
        tanim = j['tanim'] as String,
        tex = j['tex'] as String?,
        ders = j['ders'] as String?,
        yontem = j['yontem'] as String?;

  /// Aramada Türkçe büyük/küçük harf farkı (İ/i, I/ı) gözetilmez.
  bool eslesir(String sorgu) {
    final q = kucult(sorgu.trim());
    return q.isEmpty || kucult(terim).contains(q) || ingilizce.toLowerCase().contains(q) || kucult(tanim).contains(q);
  }
}

String kucult(String s) => s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

/// `assets/icerik/akademi/dersler.json` ve `assets/icerik/kutuphane/terimler.json`.
class AkademiIcerigi {
  // Future değil sonuç saklanır (bkz. YontemIcerigi).
  static List<Ders>? _dersler;
  static List<Terim>? _terimler;

  static Future<List<Ders>> dersler() async => _dersler ??= [
        for (final d in jsonDecode(await rootBundle.loadString('assets/icerik/akademi/dersler.json')) as List)
          Ders.fromJson(d as Map<String, dynamic>),
      ];

  /// Alfabetik (Türkçe harf sırasıyla) terim listesi.
  static Future<List<Terim>> terimler() async => _terimler ??= [
        for (final t in jsonDecode(await rootBundle.loadString('assets/icerik/kutuphane/terimler.json')) as List)
          Terim.fromJson(t as Map<String, dynamic>),
      ]..sort((a, b) => turkceKarsilastir(a.terim, b.terim));
}

const _alfabe = 'abcçdefgğhıijklmnoöprsştuüvyz';

/// Türkçe alfabe sırası (ç c'den sonra, ı i'den önce …); alfabe dışı karakterler kod değerine göre.
int turkceKarsilastir(String a, String b) {
  final x = kucult(a), y = kucult(b);
  for (var i = 0; i < x.length && i < y.length; i++) {
    final p = _alfabe.indexOf(x[i]), q = _alfabe.indexOf(y[i]);
    final f = (p < 0 || q < 0) ? x.codeUnitAt(i) - y.codeUnitAt(i) : p - q;
    if (f != 0) return f;
  }
  return x.length - y.length;
}
