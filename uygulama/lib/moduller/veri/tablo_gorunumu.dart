import 'package:material_ui/material_ui.dart';

import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../cekirdek/veri/veri_islemleri.dart';
import '../../veri_ekrani.dart' show geriAlinabilir;

/// Veri setini satır × sütun tablo olarak gösterir: hücreye dokun, düzenle; satır ekle / sil.
// shortcut: sayfa başına 50 satır çizilir (DataTable tüm hücreleri kurar); binlerce satırda
// two_dimensional_scrollables gibi tembel bir tabloya geçilmeli.
class TabloGorunumu extends StatefulWidget {
  const TabloGorunumu({super.key});

  static const sayfaBoyu = 50;

  @override
  State<TabloGorunumu> createState() => _TabloGorunumuState();
}

class _TabloGorunumuState extends State<TabloGorunumu> {
  var _sayfa = 0;

  VeriDeposu get _depo => VeriDeposu.ornek;

  Future<void> _hucreDuzenle(String sutun, int satir, Object? mevcut) async {
    final yeni = await showDialog<String>(
      context: context,
      builder: (_) => _HucreDiyalogu(baslik: '$sutun · ${satir + 1}. satır', ilk: eksikMi(mevcut) ? '' : '$mevcut'),
    );
    if (yeni == null) return;
    final t = yeni.trim();
    final h = hizala(_depo.veri);
    h[sutun]![satir] = t.isEmpty ? null : (num.tryParse(t.replaceAll(',', '.')) ?? t);
    _depo.uygula(h);
  }

  void _satirEkle() {
    final h = hizala(_depo.veri);
    for (final s in h.values) {
      s.add(null);
    }
    _depo.uygula(h);
    setState(() => _sayfa = (satirSayisi(h) - 1) ~/ TabloGorunumu.sayfaBoyu);
  }

  void _satirSil(int satir) {
    final once = _depo.uygula(satirlariSil(_depo.veri, {satir}));
    geriAlinabilir(context, '${satir + 1}. satır silindi', once);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _depo,
      builder: (context, _) {
        final veri = hizala(_depo.veri);
        final n = satirSayisi(veri);
        final sayfaSayisi = n == 0 ? 1 : (n / TabloGorunumu.sayfaBoyu).ceil();
        final sayfa = _sayfa.clamp(0, sayfaSayisi - 1);
        final bas = sayfa * TabloGorunumu.sayfaBoyu;
        final son = (bas + TabloGorunumu.sayfaBoyu).clamp(0, n);
        final sayiStili = tt.bodyMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
        return ListView(padding: const EdgeInsets.fromLTRB(Bosluk.m, 0, Bosluk.m, 96), children: [
          Text('$n satır · ${veri.length} sütun. Hücreye dokunarak düzenle; satır numarasına basılı tutarak sil.',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: Bosluk.s),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 40,
                // Hücreye dokunup düzenleniyor: satır en az 48 dp (dokunma alanı).
                dataRowMinHeight: 48,
                dataRowMaxHeight: 48,
                columnSpacing: Bosluk.xl,
                horizontalMargin: Bosluk.m,
                columns: [
                  DataColumn(label: Text('#', style: tt.labelMedium)),
                  for (final s in veri.keys) DataColumn(label: Text(s, style: tt.labelLarge)),
                ],
                rows: [
                  for (var i = bas; i < son; i++)
                    DataRow(
                      onLongPress: () => _satirSil(i),
                      cells: [
                        DataCell(Text('${i + 1}', style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant))),
                        for (final MapEntry(key: s, value: d) in veri.entries)
                          DataCell(
                            eksikMi(d[i]) ? Text('·', style: TextStyle(color: cs.outline)) : Text('${d[i]}', style: sayiStili),
                            onTap: () => _hucreDuzenle(s, i, d[i]),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Bosluk.s),
          // Wrap: büyük veride sayfa yazısı uzar; dar ekranda sayfa düğmeleri alt satıra iner.
          Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
            OutlinedButton.icon(onPressed: _satirEkle, icon: const Icon(Icons.add), label: const Text('Satır ekle')),
            if (sayfaSayisi > 1)
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: 'Önceki sayfa',
                  onPressed: sayfa == 0 ? null : () => setState(() => _sayfa = sayfa - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('${bas + 1}–$son / $n'),
                IconButton(
                  tooltip: 'Sonraki sayfa',
                  onPressed: sayfa >= sayfaSayisi - 1 ? null : () => setState(() => _sayfa = sayfa + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ]),
          ]),
        ]);
      },
    );
  }
}

/// Hücre düzenleme diyaloğu; controller kapanış animasyonu bitene kadar yaşasın diye kendi State'inde.
class _HucreDiyalogu extends StatefulWidget {
  final String baslik, ilk;
  const _HucreDiyalogu({required this.baslik, required this.ilk});

  @override
  State<_HucreDiyalogu> createState() => _HucreDiyaloguState();
}

class _HucreDiyaloguState extends State<_HucreDiyalogu> {
  late final _k = TextEditingController(text: widget.ilk);

  @override
  void dispose() {
    _k.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.baslik),
        content: TextField(
          controller: _k,
          autofocus: true,
          decoration: const InputDecoration(helperText: 'Boş bırakırsan değer eksik olur'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(context, _k.text), child: const Text('Kaydet')),
        ],
      );
}
