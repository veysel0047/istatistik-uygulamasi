import 'package:material_ui/material_ui.dart';

import '../kabuk.dart';
import 'dagilimlar/dagilimlar_ekrani.dart';
import 'grafik_studyosu/grafik_studyosu.dart';
import 'hesaplayicilar/hesaplayicilar_ekrani.dart';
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
];

Modul? modulBul(String kimlik) => moduller.where((m) => m.kimlik == kimlik).firstOrNull;
