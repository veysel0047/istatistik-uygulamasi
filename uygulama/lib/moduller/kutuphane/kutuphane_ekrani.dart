import 'package:material_ui/material_ui.dart';

import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/durumlar.dart';
import '../../cekirdek/bilesenler/formul_gorunumu.dart';
import '../../cekirdek/hesap/analizler.dart' show yerelKatalog;
import '../../cekirdek/icerik/akademi_icerigi.dart';
import '../../cekirdek/icerik/yontem_icerigi.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../akademi/akademi_ekrani.dart';
import '../yontem_detay/yontem_detay.dart';

const kutuphaneRengi = Color(0xFF854D0E);

/// İstatistik Kütüphanesi: terimler sözlüğü, yöntem kartları ve yöntem sayfalarındaki kaynakların listesi.
class KutuphaneEkrani extends StatelessWidget {
  const KutuphaneEkrani({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('İstatistik Kütüphanesi'),
            bottom: const TabBar(tabs: [Tab(text: 'Sözlük'), Tab(text: 'Yöntemler'), Tab(text: 'Kaynakça')]),
          ),
          body: const TabBarView(children: [_Sozluk(), _Yontemler(), _Kaynakca()]),
        ),
      );
}

Widget _ortala(Widget child) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: child),
    );

class _Sozluk extends StatefulWidget {
  const _Sozluk();
  @override
  State<_Sozluk> createState() => _SozlukState();
}

class _SozlukState extends State<_Sozluk> {
  var _sorgu = '';

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return FutureBuilder<List<Terim>>(
      future: AkademiIcerigi.terimler(),
      builder: (context, s) {
        if (s.hasError) return HataDurumu(mesaj: 'Sözlük yüklenemedi: ${s.error}');
        final tumu = s.data;
        if (tumu == null) return Iskelet.liste(adet: 8);
        final liste = tumu.where((t) => t.eslesir(_sorgu)).toList();
        return _ortala(ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Terim ara (Türkçe ya da İngilizce)'),
            onChanged: (v) => setState(() => _sorgu = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Bosluk.s),
            child: Text('${liste.length} terim', style: tt.labelMedium),
          ),
          if (liste.isEmpty)
            const BosDurum(ikon: Icons.search_off, baslik: 'Eşleşen terim yok')
          else
            for (final t in liste)
              Card(
                child: ExpansionTile(
                  title: Text(t.terim),
                  subtitle: Text(t.ingilizce, style: const TextStyle(fontStyle: FontStyle.italic)),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  childrenPadding: const EdgeInsets.fromLTRB(Bosluk.l, 0, Bosluk.l, Bosluk.m),
                  children: [
                    Text(t.tanim),
                    if (t.tex case final x?) FormulGorunumu(x),
                    _TerimBaglantilari(t),
                  ],
                ),
              ),
        ]));
      },
    );
  }
}

class _TerimBaglantilari extends StatelessWidget {
  final Terim t;
  const _TerimBaglantilari(this.t);

  @override
  Widget build(BuildContext context) {
    final yontem = t.yontem == null ? null : baglantiCoz((tur: 'yontem', ad: t.yontem!));
    return FutureBuilder<List<Ders>>(
      future: t.ders == null ? null : AkademiIcerigi.dersler(),
      builder: (context, s) {
        final ders = s.data?.where((d) => d.kimlik == t.ders).firstOrNull;
        if (yontem == null && ders == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: Bosluk.s),
          child: Wrap(spacing: Bosluk.s, runSpacing: Bosluk.s, children: [
            if (ders != null)
              ActionChip(
                avatar: const Icon(Icons.school_outlined, size: 18),
                label: Text('Ders: ${ders.baslik}'),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DersEkrani(ders))),
              ),
            if (yontem != null)
              ActionChip(avatar: Icon(yontem.ikon, size: 18), label: Text(yontem.baslik), onPressed: () => yontem.ac(context)),
          ]),
        );
      },
    );
  }
}

class _Yontemler extends StatelessWidget {
  const _Yontemler();

  @override
  Widget build(BuildContext context) {
    final kategoriler = {for (final a in yerelKatalog) a['kategori'] as String};
    return _ortala(ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
      for (final k in kategoriler) ...[
        BolumBasligi(k.toUpperCase()),
        for (final a in yerelKatalog.where((a) => a['kategori'] == k))
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(a['baslik'] as String),
              subtitle: Text(a['aciklama'] as String),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => YontemDetay(tanim: a))),
            ),
          ),
        const SizedBox(height: Bosluk.m),
      ],
    ]));
  }
}

/// Yöntem sayfalarındaki künyeler; yeni künye eklenmez, aynı künye bir kez listelenir.
Future<List<({String kunye, bool dogrulandi, List<String> yontemler})>> kaynakca() async {
  final kaynak = <String, ({bool dogrulandi, List<String> yontemler})>{};
  for (final a in yerelKatalog) {
    final i = await YontemIcerigi.yukle(a['ad'] as String);
    for (final k in i?.kaynaklar ?? const <({String kunye, bool dogrulandi})>[]) {
      final eski = kaynak[k.kunye];
      kaynak[k.kunye] = (
        dogrulandi: (eski?.dogrulandi ?? true) && k.dogrulandi,
        yontemler: [...?eski?.yontemler, a['baslik'] as String],
      );
    }
  }
  return [for (final MapEntry(:key, :value) in kaynak.entries) (kunye: key, dogrulandi: value.dogrulandi, yontemler: value.yontemler)]
    ..sort((a, b) => turkceKarsilastir(a.kunye, b.kunye));
}

class _Kaynakca extends StatelessWidget {
  const _Kaynakca();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder(
      future: kaynakca(),
      builder: (context, s) {
        if (s.hasError) return HataDurumu(mesaj: 'Kaynakça yüklenemedi: ${s.error}');
        final liste = s.data;
        if (liste == null) return Iskelet.liste(adet: 6);
        final dogrulanmayan = liste.where((k) => !k.dogrulandi).length;
        return _ortala(ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
          Text('Yöntem sayfalarında geçen ${liste.length} kaynak. '
              '$dogrulanmayan tanesi henüz bir uzman tarafından doğrulanmadı; alıntılamadan önce künyeyi özgün kaynaktan kontrol et.',
              style: tt.bodySmall),
          const SizedBox(height: Bosluk.m),
          for (final k in liste)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Bosluk.l),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SelectableText(k.kunye),
                  const SizedBox(height: Bosluk.xs),
                  Text(
                    '${k.dogrulandi ? 'Doğrulandı' : 'Doğrulanmadı'} · ${k.yontemler.join(', ')}',
                    style: tt.labelSmall?.copyWith(color: k.dogrulandi ? cs.primary : cs.onSurfaceVariant),
                  ),
                ]),
              ),
            ),
        ]));
      },
    );
  }
}
