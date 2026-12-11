/// CSV/TXT dosyasını telefonda okur: ilk satır başlık, ayırıcı (; , sekme) kendiliğinden bulunur.
/// Sayılar sayıya, boş hücreler null'a çevrilir. Ayırıcı virgül değilse ondalık virgül ("1,5") da sayıdır.
library;

class CsvHatasi implements Exception {
  final String mesaj;
  const CsvHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}

Map<String, List<dynamic>> csvOku(String metin) {
  if (metin.startsWith('﻿')) metin = metin.substring(1);
  final ayirici = _ayiriciBul(metin);
  final satirlar = _satirlar(metin, ayirici).where((s) => s.any((h) => h.trim().isNotEmpty)).toList();
  if (satirlar.length < 2) throw const CsvHatasi('Dosyada başlık satırı ve en az bir veri satırı olmalı');

  final basliklar = <String>[];
  for (final (i, h) in satirlar.first.indexed) {
    var ad = h.trim().isEmpty ? 'Sütun ${i + 1}' : h.trim();
    // Aynı adlı sütunlar birbirini ezmesin (pandas gibi: ad, ad.1, ad.2 …)
    for (var k = 1; basliklar.contains(ad); k++) {
      ad = '${h.trim()}.$k';
    }
    basliklar.add(ad);
  }
  final ondalikVirgul = ayirici != ',';
  return {
    for (final (j, ad) in basliklar.indexed)
      ad: [
        for (final s in satirlar.skip(1)) _deger(j < s.length ? s[j] : '', ondalikVirgul),
      ],
  };
}

Object? _deger(String ham, bool ondalikVirgul) {
  final s = ham.trim();
  if (s.isEmpty) return null;
  return num.tryParse(s) ?? (ondalikVirgul ? num.tryParse(s.replaceAll(',', '.')) : null) ?? s;
}

/// İlk satırda tırnak dışında en çok geçen ayırıcı.
String _ayiriciBul(String metin) {
  final ilk = metin.split('\n').first;
  var enIyi = ',', enCok = 0;
  for (final a in const [';', '\t', ',']) {
    var n = 0, tirnak = false;
    for (final c in ilk.split('')) {
      if (c == '"') tirnak = !tirnak;
      if (!tirnak && c == a) n++;
    }
    if (n > enCok) (enIyi, enCok) = (a, n);
  }
  return enIyi;
}

/// RFC 4180: tırnak içindeki ayırıcı ve satır sonu hücrenin parçasıdır; "" tek tırnaktır.
List<List<String>> _satirlar(String metin, String ayirici) {
  final sonuc = <List<String>>[];
  var satir = <String>[];
  final hucre = StringBuffer();
  var tirnak = false;
  for (var i = 0; i < metin.length; i++) {
    final c = metin[i];
    if (tirnak) {
      if (c == '"' && i + 1 < metin.length && metin[i + 1] == '"') {
        hucre.write('"');
        i++;
      } else if (c == '"') {
        tirnak = false;
      } else {
        hucre.write(c);
      }
    } else if (c == '"') {
      tirnak = true;
    } else if (c == ayirici) {
      satir.add(hucre.toString());
      hucre.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < metin.length && metin[i + 1] == '\n') i++;
      satir.add(hucre.toString());
      hucre.clear();
      sonuc.add(satir);
      satir = [];
    } else {
      hucre.write(c);
    }
  }
  if (hucre.isNotEmpty || satir.isNotEmpty) {
    satir.add(hucre.toString());
    sonuc.add(satir);
  }
  return sonuc;
}
