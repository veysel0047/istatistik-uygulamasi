import 'dart:convert';
import 'dart:io';

import 'package:istatistik_app/analiz_ekrani.dart';
import 'package:istatistik_app/cekirdek/hesap/analizler.dart';
import 'package:istatistik_app/cekirdek/icerik/akademi_icerigi.dart';
import 'package:istatistik_app/cekirdek/kod/kod_uretici.dart';
import 'package:istatistik_app/elle_giris_ekrani.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:istatistik_app/moduller/akademi/akademi_ekrani.dart';
import 'package:istatistik_app/moduller/asistan/asistan_ekrani.dart';
import 'package:istatistik_app/moduller/dagilimlar/dagilimlar_ekrani.dart';
import 'package:istatistik_app/moduller/grafik_studyosu/grafik_studyosu.dart';
import 'package:istatistik_app/moduller/hesaplayicilar/hesaplayicilar_ekrani.dart';
import 'package:istatistik_app/moduller/hesaplayicilar/tablolar.dart';
import 'package:istatistik_app/moduller/kod_lab/kod_lab_ekrani.dart';
import 'package:istatistik_app/moduller/kutuphane/kutuphane_ekrani.dart';
import 'package:istatistik_app/moduller/makine_ogrenmesi/ml_ekrani.dart';
import 'package:istatistik_app/moduller/rapor/rapor_merkezi.dart';
import 'package:istatistik_app/moduller/simulasyon/simulasyon_ekrani.dart';
import 'package:istatistik_app/moduller/veri/analiz_gecmisi.dart';
import 'package:istatistik_app/moduller/veri/tablo_gorunumu.dart';
import 'package:istatistik_app/moduller/yontem_detay/yontem_detay.dart';
import 'package:istatistik_app/sonuc_ekrani.dart';
import 'package:material_ui/material_ui.dart';

/// Erişilebilirlik ve boyut testlerinin gezdiği ekranlar. Sekmeler [Kabuk] ile açılır.
final ornekVeri = <String, List<dynamic>>{
  'boy': [170, 165, 180, 175, 168, 172, 160, 178],
  'kilo': [65, 60, 80, 72, 63, 70, 55, 77],
  'grup': ['A', 'B', 'A', 'B', 'A', 'B', 'A', 'B'],
};

Map<String, Widget Function()> ekranlar() => {
      for (final s in Sekme.values) 'sekme:${s.name}': () => const Kabuk(),
      'dagilimlar': () => const DagilimlarEkrani(),
      'hesaplayicilar': () => const HesaplayicilarEkrani(),
      'hesaplayici:${hesaplayicilar.first.baslik}': () => HesaplayiciEkrani(hesaplayicilar.first),
      'tablolar': () => const TablolarEkrani(),
      'grafik_studyosu': () => const GrafikStudyosu(),
      'simulasyon': () => const SimulasyonLab(),
      for (final d in deneyler) 'deney:${d.baslik}': d.ekran,
      'kutuphane': () => const KutuphaneEkrani(),
      'ders': () => DersEkrani(Ders.fromJson(
          (jsonDecode(File('assets/icerik/akademi/dersler.json').readAsStringSync()) as List).first as Map<String, dynamic>)),
      'rapor': () => const RaporMerkezi(),
      'asistan': () => const AsistanEkrani(),
      'kod_lab': () => const KodLabEkrani(),
      'kod:t_bagimsiz': () => KodEkrani(kodSablonu('t_bagimsiz')!),
      'ml': () => const MlEkrani(),
      'ml:lojistik': () => const LojistikEkrani(),
      'ml:kortalamalar': () => const KOrtalamalarEkrani(),
      'ml:agac': () => const KararAgaciEkrani(),
      'ml:pca': () => const PcaEkrani(),
      'gecmis': () => const AnalizGecmisiEkrani(),
      'tablo': () => const Scaffold(body: TabloGorunumu()),
      'elle_giris': () => const ElleGirisEkrani(),
      'yontem:t_bagimsiz': () => YontemDetay(tanim: yerelKatalog.firstWhere((a) => a['ad'] == 't_bagimsiz')),
      'form:anova': () => AnalizFormu(tanim: yerelKatalog.firstWhere((a) => a['ad'] == 'anova'), veri: ornekVeri),
      'sonuc:tanimlayici': () =>
          SonucEkrani(baslik: 'Tanımlayıcı', sonuc: hesapla('tanimlayici', ornekVeri, {'sutunlar': ['boy', 'kilo']})),
      'sonuc:sacilim': () => SonucEkrani(baslik: 'Saçılım', sonuc: hesapla('sacilim', ornekVeri, {'x': 'boy', 'y': 'kilo'})),
      'sonuc:regresyon': () =>
          SonucEkrani(baslik: 'Regresyon', sonuc: hesapla('regresyon', ornekVeri, {'y': 'kilo', 'x': ['boy']})),
      // 2×2, beklenen frekanslar 5'ten küçük: uyarı kartı da sınanır.
      'sonuc:ki_kare': () =>
          SonucEkrani(baslik: 'Ki-kare', sonuc: hesapla('ki_kare', ornekVeri, {'sutun1': 'grup', 'sutun2': 'grup'})),
    };

Sekme? sekmesi(String ad) => ad.startsWith('sekme:') ? Sekme.values.byName(ad.substring(6)) : null;
