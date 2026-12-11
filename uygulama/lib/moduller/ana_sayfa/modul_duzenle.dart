import 'package:material_ui/material_ui.dart';

import '../../cekirdek/ayarlar/tercihler.dart';
import '../../cekirdek/bilesenler/modul_karti.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../modul_kaydi.dart';

/// Ana sayfa modüllerini sıralama, sabitleme ve gizleme sayfası. "Kaydet"e basılınca kalıcı olur.
Future<void> moduluDuzenle(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _ModulDuzenle(),
    );

class _ModulDuzenle extends StatefulWidget {
  const _ModulDuzenle();

  @override
  State<_ModulDuzenle> createState() => _ModulDuzenleState();
}

class _ModulDuzenleState extends State<_ModulDuzenle> {
  final t = Tercihler.ornek;
  late final sira = t.sirala([for (final m in moduller) m.kimlik]);
  late final gizli = {...t.gizliModuller};
  late final sabit = {...t.sabitModuller};

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Bosluk.xl),
        child: Text('Modülleri düzenle', style: tt.titleLarge),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Bosluk.xl, Bosluk.xs, Bosluk.xl, Bosluk.s),
        child: Text('Sürükleyerek sırala. Raptiye ile büyük kart yap, anahtarla gizle.',
            style: tt.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ),
      Flexible(
        child: ReorderableListView(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          onReorderItem: (eski, yeni) => setState(() => sira.insert(yeni, sira.removeAt(eski))),
          children: [
            for (final (i, k) in sira.indexed)
              _satir(context, modulBul(k)!, i),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(Bosluk.l),
        // Dar ekranda / büyük yazıda düğmeler alt alta geçer.
        child: OverflowBar(alignment: MainAxisAlignment.spaceBetween, overflowAlignment: OverflowBarAlignment.end, children: [
          TextButton(
            onPressed: () => setState(() {
              sira
                ..clear()
                ..addAll([for (final m in moduller) m.kimlik]);
              gizli.clear();
              sabit.clear();
            }),
            child: const Text('Varsayılana dön'),
          ),
          FilledButton(
            onPressed: () async {
              await t.moduluDuzenle(sira: sira, gizli: gizli, sabit: sabit);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Kaydet'),
          ),
        ]),
      ),
    ]);
  }

  Widget _satir(BuildContext context, Modul m, int i) {
    final gorunur = !gizli.contains(m.kimlik);
    final sabitMi = sabit.contains(m.kimlik);
    return ListTile(
      key: ValueKey(m.kimlik),
      leading: ReorderableDragStartListener(
        index: i,
        child: Semantics(label: '${m.ad} modülünü taşı', child: const Icon(Icons.drag_indicator)),
      ),
      title: Text(m.ad, overflow: TextOverflow.ellipsis, style: TextStyle(color: modulTonlari(context, m.renk).primary)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: sabitMi ? 'Sabitlemeyi kaldır' : 'Büyük kart olarak sabitle',
          isSelected: sabitMi,
          onPressed: gorunur ? () => setState(() => sabitMi ? sabit.remove(m.kimlik) : sabit.add(m.kimlik)) : null,
          icon: const Icon(Icons.push_pin_outlined),
          selectedIcon: const Icon(Icons.push_pin),
        ),
        Semantics(
          label: '${m.ad} ana sayfada görünsün',
          child: Switch(
            value: gorunur,
            onChanged: (v) => setState(() => v ? gizli.remove(m.kimlik) : gizli.add(m.kimlik)),
          ),
        ),
      ]),
    );
  }
}
