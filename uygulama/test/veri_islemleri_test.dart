import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/veri/veri_islemleri.dart';

void main() {
  final veri = <String, List<dynamic>>{
    'boy': [170, 165, null, 180, 175, 300],
    'cins': ['K', 'E', 'K', '', 'E', 'K'],
    'kisa': [1, 2, 3],
  };

  test('hizalama ve eksik sayıları', () {
    expect(satirSayisi(veri), 6);
    expect(hizala(veri)['kisa'], [1, 2, 3, null, null, null]);
    expect(eksikSayilari(veri), {'boy': 1, 'cins': 1, 'kisa': 3});
    expect(sayisalMi(veri['boy']!), isTrue);
    expect(sayisalMi(veri['cins']!), isFalse);
    expect(veri['kisa']!.length, 3, reason: 'girdi değişmemeli');
  });

  test('eksik satırları silme satırları birlikte taşır', () {
    final r = eksikSatirlariSil(veri, ['boy', 'cins']);
    expect(r['boy'], [170, 165, 175, 300]);
    expect(r['cins'], ['K', 'E', 'E', 'K']);
    expect(r['kisa'], [1, 2, null, null]);
  });

  test('eksik doldurma', () {
    final o = eksikDoldur(veri, 'boy', Doldurma.ortalama);
    expect(o.deger, 198);
    expect(o.veri['boy']![2], 198);
    expect(eksikDoldur(veri, 'boy', Doldurma.medyan).deger, 175);
    expect(eksikDoldur(veri, 'cins', Doldurma.mod).veri['cins'], ['K', 'E', 'K', 'K', 'E', 'K']);
    expect(() => eksikDoldur(veri, 'cins', Doldurma.ortalama), throwsFormatException);
  });

  test('aykırı değer Tukey ölçütüyle bulunur', () {
    // Sayısal: 165 170 175 180 300 → Q1 170, Q3 180, IQR 10 → [155, 195]
    final a = aykirilar(veri, 'boy');
    expect(a.satirlar, [5]);
    expect((a.alt, a.ust), (155.0, 195.0));
    expect(eksikYap(veri, 'boy', {5})['boy']![5], isNull);
    expect(satirlariSil(veri, {5})['boy'], [170, 165, null, 180, 175]);
  });

  test('filtre', () {
    expect(filtrele(veri, 'boy', Kosul.buyukEsit, '175')['boy'], [180, 175, 300]);
    expect(filtrele(veri, 'boy', Kosul.esit, '170,0')['cins'], ['K']);
    expect(filtrele(veri, 'cins', Kosul.esit, 'E')['boy'], [165, 175]);
    expect(filtrele(veri, 'cins', Kosul.esitDegil, 'E')['boy'], [170, null, 300], reason: 'eksik cins elenir');
    expect(filtrele({'a': ['Ankara', 'İzmir', 'ankara']}, 'a', Kosul.icerir, 'ANK')['a'], ['Ankara', 'ankara']);
    expect(() => filtrele(veri, 'cins', Kosul.buyuk, '3'), throwsFormatException);
    expect(() => filtrele(veri, 'boy', Kosul.buyuk, 'abc'), throwsFormatException);
  });

  test('sıralama kararlı, eksikler sonda', () {
    final r = sirala(veri, 'boy');
    expect(r['boy'], [165, 170, 175, 180, 300, null]);
    expect(r['cins'], ['E', 'K', 'E', '', 'K', 'K']);
    expect(sirala(veri, 'boy', artan: false)['boy'], [300, 180, 175, 170, 165, null]);
    expect(sirala(veri, 'cins')['boy'], [165, 175, 170, null, 300, 180], reason: 'E < K, eşitler özgün sırada, boş metin eksik sayılır');
  });

  test('dönüştürme', () {
    final x = [1, 4, null, 0, -1];
    final ln = donustur(x, Donusum.ln);
    expect(ln.degerler, [0.0, math.log(4), null, null, null]);
    expect(ln.tanimsiz, 2);
    expect(donustur(x, Donusum.karekok).degerler, [1.0, 2.0, null, 0.0, null]);
    expect(donustur(x, Donusum.ters).tanimsiz, 1);
    final z = donustur([2, 4, 6], Donusum.z).degerler;
    expect(z, [-1.0, 0.0, 1.0]);
    expect(donustur([10, 20, 10, 30], Donusum.sira).degerler, [1.5, 3.0, 1.5, 4.0]);
    expect(() => donustur([5, 5], Donusum.z), throwsFormatException);
    expect(() => donustur(['a'], Donusum.kare), throwsFormatException);
  });

  test('iki sütundan yeni sütun', () {
    final v = <String, List<dynamic>>{'a': [6, 4, null], 'b': [3, 0, 1]};
    expect(birlestir(v, 'a', Islem.bol, 'b'), [2.0, null, null]);
    expect(birlestir(v, 'a', Islem.cikar, 'b'), [3.0, 4.0, null]);
  });

  test('tür değiştirme', () {
    final s = sayiyaCevir(['1', '2,5', 'x', null, ' ', 7.0]);
    expect(s.degerler, [1, 2.5, null, null, null, 7]);
    expect(s.cevrilemeyen, 1);
    expect(metneCevir([1, 2.0, 2.5, null]), ['1', '2', '2.5', null]);
  });
}
