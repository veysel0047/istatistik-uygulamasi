import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bir yöntemin öğretici içeriği: `assets/icerik/yontemler/<ad>.json`.
class YontemIcerigi {
  final String ad, ozet, tanim, apa;
  final List<String> neden, varsayimlar, yorum, ileri;
  final Hipotezler? hipotezler;
  final List<Formul> formuller;
  final Ornek ornek;
  final Kod kod;
  final List<({String soru, String cevap})> alistirmalar;
  final List<({String kunye, bool dogrulandi})> kaynaklar;

  YontemIcerigi.fromJson(Map<String, dynamic> j)
      : ad = j['ad'] as String,
        ozet = j['ozet'] as String,
        tanim = j['tanim'] as String,
        apa = j['apa'] as String,
        neden = _metinler(j['neden']),
        varsayimlar = _metinler(j['varsayimlar']),
        yorum = _metinler(j['yorum']),
        ileri = _metinler(j['ileri']),
        hipotezler = j['hipotezler'] == null ? null : Hipotezler.fromJson(j['hipotezler'] as Map<String, dynamic>),
        formuller = [for (final f in j['formuller'] as List) Formul.fromJson(f as Map<String, dynamic>)],
        ornek = Ornek.fromJson(j['ornek'] as Map<String, dynamic>),
        kod = Kod.fromJson(j['kod'] as Map<String, dynamic>),
        alistirmalar = [
          for (final a in j['alistirmalar'] as List) (soru: a['soru'] as String, cevap: a['cevap'] as String),
        ],
        kaynaklar = [
          for (final k in j['kaynaklar'] as List) (kunye: k['kunye'] as String, dogrulandi: k['dogrulandi'] == true),
        ];

  static List<String> _metinler(Object? l) => [for (final e in (l as List?) ?? const []) e as String];

  // Future değil sonuç saklanır: tamamlanmış bir Future başka bir Zone'da (ör. testler arasında) dinlenemeyebilir.
  static final _onbellek = <String, YontemIcerigi?>{};

  /// İçerik dosyası yoksa null döner (her analizin henüz sayfası olmayabilir).
  static Future<YontemIcerigi?> yukle(String ad) async {
    if (_onbellek.containsKey(ad)) return _onbellek[ad];
    YontemIcerigi? i;
    try {
      final metin = await rootBundle.loadString('assets/icerik/yontemler/$ad.json');
      i = YontemIcerigi.fromJson(jsonDecode(metin) as Map<String, dynamic>);
    } on FlutterError {
      i = null;
    }
    return _onbellek[ad] = i;
  }
}

class Hipotezler {
  final String h0, h1;
  final String? aciklama;
  Hipotezler.fromJson(Map<String, dynamic> j)
      : h0 = j['h0'] as String,
        h1 = j['h1'] as String,
        aciklama = j['aciklama'] as String?;
}

class Formul {
  final String ad, tex;
  final String? aciklama;
  Formul.fromJson(Map<String, dynamic> j)
      : ad = j['ad'] as String,
        tex = j['tex'] as String,
        aciklama = j['aciklama'] as String?;
}

class Ornek {
  final String aciklama;
  final Map<String, List<dynamic>> veri;
  final Map<String, dynamic> parametreler, beklenen;
  final List<({String metin, String? tex})> adimlar;
  Ornek.fromJson(Map<String, dynamic> j)
      : aciklama = j['aciklama'] as String,
        veri = (j['veri'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as List<dynamic>)),
        parametreler = j['parametreler'] as Map<String, dynamic>,
        beklenen = j['beklenen'] as Map<String, dynamic>,
        adimlar = [for (final a in j['adimlar'] as List) (metin: a['metin'] as String, tex: a['tex'] as String?)];
}

class Kod {
  final String r, python, spss;
  Kod.fromJson(Map<String, dynamic> j)
      : r = j['r'] as String,
        python = j['python'] as String,
        spss = j['spss'] as String;
}
