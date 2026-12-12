import 'package:material_ui/material_ui.dart';

import 'analiz_ekrani.dart';
import 'guncelleme.dart';
import 'moduller/akademi/akademi_ekrani.dart';
import 'moduller/ana_sayfa/ana_sayfa.dart';
import 'moduller/ayarlar/ayarlar_ekrani.dart';
import 'veri_ekrani.dart';

enum Sekme { anaSayfa, veri, analiz, ogren, ayarlar }

/// Uygulamanın iskeleti: telefonda alt çubuk, 600 dp ve üstünde (tablet, yatay) yan ray.
class Kabuk extends StatefulWidget {
  const Kabuk({super.key});

  /// Açık sekme; modül kartları ve kısayollar sekme değiştirmek için bunu kullanır.
  static final sekme = ValueNotifier<int>(Sekme.anaSayfa.index);

  static const genisEkran = 600.0;

  @override
  State<Kabuk> createState() => _KabukState();
}

class _KabukState extends State<Kabuk> {
  static const _hedefler = [
    (Icons.space_dashboard_outlined, Icons.space_dashboard, 'Ana sayfa'),
    (Icons.table_view_outlined, Icons.table_view, 'Veri'),
    (Icons.analytics_outlined, Icons.analytics, 'Analiz'),
    (Icons.school_outlined, Icons.school, 'Öğren'),
    (Icons.tune_outlined, Icons.tune, 'Ayarlar'),
  ];

  late final AppLifecycleListener _yasam;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => Guncelleme.kontrolEt(context));
    // Arka plandan dönüşte de sor: uygulama hiç kapatılmasa da güncelleme görülsün.
    _yasam = AppLifecycleListener(onResume: () => Guncelleme.kontrolEt(context));
  }

  @override
  void dispose() {
    _yasam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Kabuk.sekme,
      builder: (context, secili, _) {
        final govde = IndexedStack(index: secili, children: const [
          AnaSayfa(),
          VeriEkrani(),
          AnalizListesi(),
          AkademiEkrani(),
          AyarlarEkrani(),
        ]);
        void sec(int i) => Kabuk.sekme.value = i;
        final genis = MediaQuery.sizeOf(context).width >= Kabuk.genisEkran;

        return PopScope(
          // Geri tuşu önce ana sayfaya döner, sonra uygulamadan çıkar.
          canPop: secili == Sekme.anaSayfa.index,
          onPopInvokedWithResult: (cikti, _) {
            if (!cikti) sec(Sekme.anaSayfa.index);
          },
          child: Scaffold(
            body: genis
                ? Row(children: [
                    NavigationRail(
                      selectedIndex: secili,
                      onDestinationSelected: sec,
                      labelType: NavigationRailLabelType.all,
                      groupAlignment: -0.85,
                      destinations: [
                        for (final (ikon, seciliIkon, ad) in _hedefler)
                          NavigationRailDestination(icon: Icon(ikon), selectedIcon: Icon(seciliIkon), label: Text(ad)),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: govde),
                  ])
                : govde,
            bottomNavigationBar: genis
                ? null
                : NavigationBar(
                    selectedIndex: secili,
                    onDestinationSelected: sec,
                    destinations: [
                      for (final (ikon, seciliIkon, ad) in _hedefler)
                        NavigationDestination(icon: Icon(ikon), selectedIcon: Icon(seciliIkon), label: ad),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
