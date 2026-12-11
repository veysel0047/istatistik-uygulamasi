import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';

import '../../analiz_ekrani.dart';
import '../../cekirdek/ayarlar/ayarlar.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/durumlar.dart';
import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/hesap/analizler.dart';
import '../../cekirdek/icerik/yontem_icerigi.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../sonuc_ekrani.dart';

/// Bir yöntemin öğretici sayfası. Hangi sekmelerin görüneceğini kullanıcı modu belirler.
class YontemDetay extends StatelessWidget {
  final Map<String, dynamic> tanim;
  const YontemDetay({super.key, required this.tanim});

  String get _ad => tanim['ad'] as String;
  String get _baslik => tanim['baslik'] as String;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Ayarlar.ornek,
      builder: (context, _) => FutureBuilder<YontemIcerigi?>(
        future: YontemIcerigi.yukle(_ad),
        builder: (context, s) {
          // Mod değişince gelen yeni Future beklenirken eski içerik gösterilmeye devam eder.
          if (!s.hasData && s.connectionState != ConnectionState.done) {
            return Scaffold(
              appBar: AppBar(title: Text(_baslik)),
              body: Iskelet.liste(adet: 5),
            );
          }
          final i = s.data;
          if (i == null) {
            return Scaffold(
              appBar: AppBar(title: Text(_baslik)),
              body: const BosDurum(
                ikon: Icons.menu_book_outlined,
                baslik: 'Bu yöntemin sayfası henüz hazır değil',
              ),
            );
          }
          final mod = Ayarlar.ornek.mod;
          final ortaMi = mod.index >= KullaniciModu.orta.index;
          final ileriMi = mod.index >= KullaniciModu.ileri.index;
          final sekmeler = <(String, Widget)>[
            ('Genel', _Genel(i, hipotezGoster: ortaMi)),
            if (ortaMi) ('Formüller', _Formuller(i)),
            ('Örnek', _OrnekSekmesi(i, tanim: tanim)),
            ('Yorum', _Yorum(i, apaGoster: ortaMi)),
            if (ileriMi) ('Kod', _KodSekmesi(i)),
            ('Alıştırmalar', _Alistirmalar(i)),
            if (ileriMi)
              ('İleri', _Ileri(i, kaynakGoster: mod == KullaniciModu.akademik)),
          ];
          return DefaultTabController(
            // Mod değişince sekme sayısı değişir; denetleyici yeniden kurulsun.
            key: ValueKey(mod),
            length: sekmeler.length,
            child: Scaffold(
              appBar: AppBar(
                title: Text(_baslik),
                actions: [
                  TextButton.icon(
                    onPressed: () => _modSec(context),
                    icon: const Icon(Icons.school_outlined, size: 18),
                    label: Text(mod.ad),
                  ),
                ],
                bottom: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final (ad, _) in sekmeler) Tab(text: ad)],
                ),
              ),
              body: TabBarView(children: [for (final (_, w) in sekmeler) w]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _modSec(BuildContext context) async {
    final a = Ayarlar.ornek;
    final secilen = await showDialog<KullaniciModu>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Ayrıntı düzeyi'),
        children: [
          for (final (m, aciklama) in [
            (KullaniciModu.baslangic, 'Tanım, örnek, yorum ve alıştırmalar'),
            (KullaniciModu.orta, '+ formüller, hipotezler, APA raporu'),
            (KullaniciModu.ileri, '+ R, Python, SPSS kodu ve ileri notlar'),
            (KullaniciModu.akademik, '+ kaynaklar'),
          ])
            ListTile(
              title: Text(m.ad),
              subtitle: Text(aciklama),
              selected: m == a.mod,
              trailing: m == a.mod ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, m),
            ),
        ],
      ),
    );
    if (secilen != null) await a.guncelle((a) => a.mod = secilen);
  }
}

/// Sekme gövdesi: kaydırılabilir, geniş ekranda okunur genişlikte.
class _Sayfa extends StatelessWidget {
  final List<Widget> children;
  const _Sayfa(this.children);

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          Bosluk.l,
          Bosluk.l,
          Bosluk.l,
          Bosluk.xxl,
        ),
        children: children,
      ),
    ),
  );
}

class _Formul extends StatelessWidget {
  final String tex;
  const _Formul(this.tex);

  @override
  Widget build(BuildContext context) {
    // Kalın yazı, formüldeki değişkenleri dik ve kalın gösterir; matematik normal ağırlıkla çizilir.
    final stil = Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w400);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: Bosluk.s),
      child: Math.tex(
        tex,
        textStyle: stil,
        onErrorFallback: (e) => Text(tex, style: stil),
      ),
    );
  }
}

Widget _maddeler(BuildContext context, List<String> l) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    for (final m in l)
      Padding(
        padding: const EdgeInsets.only(bottom: Bosluk.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, right: Bosluk.m),
              child: Icon(
                Icons.circle,
                size: 6,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            Expanded(child: Text(m)),
          ],
        ),
      ),
  ],
);

Widget _kart(List<Widget> children) => Card(
  child: Padding(
    padding: const EdgeInsets.all(Bosluk.l),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  ),
);

class _Genel extends StatelessWidget {
  final YontemIcerigi i;
  final bool hipotezGoster;
  const _Genel(this.i, {required this.hipotezGoster});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return _Sayfa([
      Text(i.ozet, style: tt.titleMedium),
      const SizedBox(height: Bosluk.l),
      const BolumBasligi('TANIM'),
      Text(i.tanim),
      const SizedBox(height: Bosluk.xl),
      const BolumBasligi('NE ZAMAN KULLANILIR'),
      _maddeler(context, i.neden),
      const SizedBox(height: Bosluk.l),
      const BolumBasligi('VARSAYIMLAR'),
      _maddeler(context, i.varsayimlar),
      if (hipotezGoster && i.hipotezler != null) ...[
        const SizedBox(height: Bosluk.l),
        const BolumBasligi('HİPOTEZLER'),
        _kart([
          _Formul(i.hipotezler!.h0),
          _Formul(i.hipotezler!.h1),
          if (i.hipotezler!.aciklama case final a?) ...[
            const SizedBox(height: Bosluk.s),
            Text(a, style: tt.bodySmall),
          ],
        ]),
      ],
    ]);
  }
}

class _Formuller extends StatelessWidget {
  final YontemIcerigi i;
  const _Formuller(this.i);

  @override
  Widget build(BuildContext context) => _Sayfa([
    for (final f in i.formuller)
      _kart([
        Text(f.ad, style: Theme.of(context).textTheme.titleSmall),
        _Formul(f.tex),
        if (f.aciklama case final a?)
          Text(a, style: Theme.of(context).textTheme.bodySmall),
      ]),
  ]);
}

class _OrnekSekmesi extends StatelessWidget {
  final YontemIcerigi i;
  final Map<String, dynamic> tanim;
  const _OrnekSekmesi(this.i, {required this.tanim});

  void _ornekleHesapla(BuildContext context) {
    final Map<String, dynamic> sonuc;
    try {
      sonuc = hesapla(i.ad, i.ornek.veri, {
        ...i.ornek.parametreler,
        if (i.ornek.parametreler.containsKey('alfa'))
          'alfa': Ayarlar.ornek.alfa,
      });
    } on AnalizHatasi catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.mesaj)));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SonucEkrani(baslik: '${tanim['baslik']} · örnek', sonuc: sonuc),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final veri = i.ornek.veri;
    final satir = veri.values.fold(0, (m, l) => l.length > m ? l.length : m);
    final kullaniciVerisi = VeriDeposu.ornek.veri;
    return _Sayfa([
      Text(i.ornek.aciklama),
      const SizedBox(height: Bosluk.l),
      const BolumBasligi('ÖRNEK VERİ'),
      Card(
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 40,
            dataRowMinHeight: 32,
            dataRowMaxHeight: 36,
            columns: [for (final k in veri.keys) DataColumn(label: Text(k))],
            rows: [
              for (var r = 0; r < satir; r++)
                DataRow(
                  cells: [
                    for (final l in veri.values)
                      DataCell(Text(r < l.length ? '${l[r] ?? ''}' : '')),
                  ],
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: Bosluk.m),
      FilledButton.icon(
        onPressed: () => _ornekleHesapla(context),
        icon: const Icon(Icons.play_arrow),
        label: const Text('Bu örnekle hesapla'),
      ),
      if (kullaniciVerisi.isNotEmpty) ...[
        const SizedBox(height: Bosluk.s),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AnalizFormu(tanim: tanim, veri: kullaniciVerisi),
            ),
          ),
          icon: const Icon(Icons.table_chart_outlined),
          label: const Text('Kendi verimle hesapla'),
        ),
      ],
      const SizedBox(height: Bosluk.xl),
      const BolumBasligi('ADIM ADIM'),
      for (final (n, a) in i.ornek.adimlar.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: Bosluk.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 12,
                child: Text(
                  '${n + 1}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              const SizedBox(width: Bosluk.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.metin),
                    if (a.tex case final t?) _Formul(t),
                  ],
                ),
              ),
            ],
          ),
        ),
    ]);
  }
}

class _Kopyalanabilir extends StatelessWidget {
  final String metin;
  final bool kod;
  const _Kopyalanabilir(this.metin, {this.kod = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: kod ? cs.surfaceContainerHigh : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Bosluk.l,
          Bosluk.s,
          Bosluk.s,
          Bosluk.l,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final mesajci = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: metin));
                  mesajci.showSnackBar(
                    const SnackBar(content: Text('Kopyalandı')),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Kopyala'),
              ),
            ),
            if (kod)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  metin,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              )
            else
              SelectableText(metin),
          ],
        ),
      ),
    );
  }
}

class _Yorum extends StatelessWidget {
  final YontemIcerigi i;
  final bool apaGoster;
  const _Yorum(this.i, {required this.apaGoster});

  @override
  Widget build(BuildContext context) => _Sayfa([
    const BolumBasligi('SONUCU NASIL OKURUM'),
    for (final p in i.yorum)
      Padding(
        padding: const EdgeInsets.only(bottom: Bosluk.m),
        child: Text(p),
      ),
    if (apaGoster) ...[
      const SizedBox(height: Bosluk.l),
      const BolumBasligi('APA 7 RAPORU'),
      _Kopyalanabilir(i.apa),
    ],
  ]);
}

class _KodSekmesi extends StatefulWidget {
  final YontemIcerigi i;
  const _KodSekmesi(this.i);

  @override
  State<_KodSekmesi> createState() => _KodSekmesiState();
}

class _KodSekmesiState extends State<_KodSekmesi> {
  var _dil = 'R';

  @override
  Widget build(BuildContext context) {
    final k = widget.i.kod;
    final kod = switch (_dil) {
      'R' => k.r,
      'Python' => k.python,
      _ => k.spss,
    };
    return _Sayfa([
      SegmentedButton<String>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 'R', label: Text('R')),
          ButtonSegment(value: 'Python', label: Text('Python')),
          ButtonSegment(value: 'SPSS', label: Text('SPSS')),
        ],
        selected: {_dil},
        onSelectionChanged: (s) => setState(() => _dil = s.first),
      ),
      const SizedBox(height: Bosluk.s),
      _Kopyalanabilir(kod, kod: true),
      Text(
        'Kod, "Örnek" sekmesindeki veriyi kullanır.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ]);
  }
}

class _Alistirmalar extends StatelessWidget {
  final YontemIcerigi i;
  const _Alistirmalar(this.i);

  @override
  Widget build(BuildContext context) => _Sayfa([
    for (final (n, a) in i.alistirmalar.indexed)
      Card(
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          shape: const Border(),
          title: Text('${n + 1}. ${a.soru}'),
          subtitle: const Text('Cevabı görmek için dokun'),
          childrenPadding: const EdgeInsets.fromLTRB(
            Bosluk.l,
            0,
            Bosluk.l,
            Bosluk.l,
          ),
          expandedAlignment: Alignment.centerLeft,
          children: [Text(a.cevap)],
        ),
      ),
  ]);
}

class _Ileri extends StatelessWidget {
  final YontemIcerigi i;
  final bool kaynakGoster;
  const _Ileri(this.i, {required this.kaynakGoster});

  @override
  Widget build(BuildContext context) => _Sayfa([
    const BolumBasligi('İLERİ NOTLAR'),
    _maddeler(context, i.ileri),
    if (kaynakGoster) ...[
      const SizedBox(height: Bosluk.l),
      const BolumBasligi('KAYNAKLAR'),
      for (final k in i.kaynaklar)
        Card(
          child: ListTile(
            title: Text(k.kunye),
            subtitle: k.dogrulandi
                ? null
                : const Text('Künye henüz doğrulanmadı'),
          ),
        ),
    ],
  ]);
}
