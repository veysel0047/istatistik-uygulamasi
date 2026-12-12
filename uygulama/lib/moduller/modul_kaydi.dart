import 'package:material_ui/material_ui.dart';

import '../kabuk.dart';
import 'akademi/akademi_ekrani.dart';
import 'asistan/asistan_ekrani.dart';
import 'dagilimlar/dagilimlar_ekrani.dart';
import 'grafik_studyosu/grafik_studyosu.dart';
import 'hesaplayicilar/hesaplayicilar_ekrani.dart';
import 'kod_lab/kod_lab_ekrani.dart';
import 'kutuphane/kutuphane_ekrani.dart';
import 'makine_ogrenmesi/ml_ekrani.dart';
import 'rapor/rapor_merkezi.dart';
import 'simulasyon/simulasyon_ekrani.dart';

/// Ana sayfadaki bir çalışma alanı. Yalnız çalışan modüller kayıtlıdır (plan K6): sahte kart yok.
class Modul {
  final String kimlik;
  final String ad;
  final String aciklama;
  final IconData ikon;

  /// Modülün kimlik rengi; açık ve koyu temada okunur kalması için tonları temadan türetilir.
  final Color renk;
  final void Function(BuildContext context) ac;

  const Modul({
    required this.kimlik,
    required this.ad,
    required this.aciklama,
    required this.ikon,
    required this.renk,
    required this.ac,
  });
}

final List<Modul> moduller = [
  Modul(
    kimlik: 'analiz',
    ad: 'Analiz Merkezi',
    aciklama: 'Hipotez testleri, korelasyon, regresyon',
    ikon: Icons.analytics_outlined,
    renk: const Color(0xFF5148CC),
    ac: (_) => Kabuk.sekme.value = Sekme.analiz.index,
  ),
  Modul(
    kimlik: 'veri',
    ad: 'Veri Yönetimi',
    aciklama: 'Tablo, eksik veri, filtre, dönüştürme; CSV, Excel, SPSS',
    ikon: Icons.table_view_outlined,
    renk: const Color(0xFF0D9488),
    ac: (_) => Kabuk.sekme.value = Sekme.veri.index,
  ),
  Modul(
    kimlik: 'grafik',
    ad: 'Grafik Stüdyosu',
    aciklama: 'Histogram, kutu ve saçılım grafikleri',
    ikon: Icons.scatter_plot_outlined,
    renk: grafikRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const GrafikStudyosu())),
  ),
  Modul(
    kimlik: 'dagilimlar',
    ad: 'Olasılık Dağılımları',
    aciklama: 'Normal, t, χ², F, binom, Poisson: olasılık ve kritik değer',
    ikon: Icons.area_chart_outlined,
    renk: dagilimRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const DagilimlarEkrani())),
  ),
  Modul(
    kimlik: 'hesaplayicilar',
    ad: 'İstatistiksel Hesaplayıcılar',
    aciklama: 'Güven aralığı, etki büyüklüğü, güç, örneklem, tablolar',
    ikon: Icons.calculate_outlined,
    renk: hesaplayiciRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const HesaplayicilarEkrani())),
  ),
  Modul(
    kimlik: 'simulasyon',
    ad: 'Simülasyon Laboratuvarı',
    aciklama: 'Merkezî limit teoremi, örnekleme dağılımı, büyük sayılar, güven aralığı kapsamı',
    ikon: Icons.casino_outlined,
    renk: simulasyonRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const SimulasyonLab())),
  ),
  Modul(
    kimlik: 'akademi',
    ad: 'İstatistik Akademisi',
    aciklama: 'Temelden ileriye 8 ders, kısa sorular, ilerleme takibi',
    ikon: Icons.school_outlined,
    renk: akademiRengi,
    ac: (_) => Kabuk.sekme.value = Sekme.ogren.index,
  ),
  Modul(
    kimlik: 'kutuphane',
    ad: 'İstatistik Kütüphanesi',
    aciklama: 'Terimler sözlüğü, yöntem kartları, kaynakça',
    ikon: Icons.local_library_outlined,
    renk: kutuphaneRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const KutuphaneEkrani())),
  ),
  Modul(
    kimlik: 'rapor',
    ad: 'Akademik Rapor Merkezi',
    aciklama: 'Analiz sonuçlarından APA 7 metin ve tablo, PDF',
    ikon: Icons.description_outlined,
    renk: raporRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const RaporMerkezi())),
  ),
  Modul(
    kimlik: 'asistan',
    ad: 'Akıllı İstatistik Asistanı',
    aciklama: 'Birkaç soruyla araştırmana uygun yöntemi bul',
    ikon: Icons.assistant_outlined,
    renk: asistanRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const AsistanEkrani())),
  ),
  Modul(
    kimlik: 'kod_lab',
    ad: 'R ve Python Kod Laboratuvarı',
    aciklama: 'Seçtiğin analiz ve sütunlar için R, Python, SPSS kodu',
    ikon: Icons.code,
    renk: kodLabRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const KodLabEkrani())),
  ),
  Modul(
    kimlik: 'ml',
    ad: 'Makine Öğrenmesi',
    aciklama: 'Lojistik regresyon, kümeleme, karar ağacı, PCA',
    ikon: Icons.hub_outlined,
    renk: mlRengi,
    ac: (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const MlEkrani())),
  ),
];

Modul? modulBul(String kimlik) => moduller.where((m) => m.kimlik == kimlik).firstOrNull;
