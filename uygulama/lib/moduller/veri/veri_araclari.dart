import 'package:material_ui/material_ui.dart';

import '../../cekirdek/depolama/veri_deposu.dart';
import '../../cekirdek/hesap/analizler.dart' show Veri;
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../cekirdek/veri/veri_islemleri.dart';
import '../../sonuc_ekrani.dart';
import '../../veri_ekrani.dart' show geriAlinabilir;

VeriDeposu get _depo => VeriDeposu.ornek;

String _goster(Object? v) => eksikMi(v) ? '·' : (v is double ? SonucEkrani.bicim(v) : '$v');

/// Veri araçları: her biri sonucu önizler, uygulayınca "Geri al" sunar.
final List<({String baslik, String aciklama, IconData ikon, Widget Function() ekran})> veriAraclari = [
  (baslik: 'Eksik veri', aciklama: 'Eksik satırları sil ya da ortalama, medyan, mod ile doldur', ikon: Icons.format_color_reset_outlined, ekran: () => const _EksikVeri()),
  (baslik: 'Aykırı değerler', aciklama: 'Tukey ölçütüyle bul; eksik yap ya da satırı sil', ikon: Icons.scatter_plot_outlined, ekran: () => const _Aykiri()),
  (baslik: 'Filtrele', aciklama: 'Koşulu sağlayan satırları tut', ikon: Icons.filter_alt_outlined, ekran: () => const _Filtre()),
  (baslik: 'Sırala', aciklama: 'Satırları bir sütuna göre sırala', ikon: Icons.sort, ekran: () => const _Sirala()),
  (baslik: 'Dönüştür / hesapla', aciklama: 'ln, √, z-puanı, sıra ya da iki sütundan yeni sütun', ikon: Icons.functions, ekran: () => const _Donustur()),
  (baslik: 'Değişken türü', aciklama: 'Sütunu sayısal ya da kategorik yap', ikon: Icons.swap_horiz, ekran: () => const _Tur()),
];

/// Araç sayfalarının ortak iskeleti: form, önizleme ya da hata, Uygula düğmesi.
class _Iskelet extends StatelessWidget {
  final String baslik;
  final List<Widget> form;
  final String? onizleme, hata;

  /// Değişiklik yoksa null; varsa (yeni veri, geri al mesajı).
  final (Veri, String)? Function()? uygula;

  const _Iskelet({required this.baslik, required this.form, this.onizleme, this.hata, this.uygula});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(baslik)),
      body: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
        for (final w in form) Padding(padding: const EdgeInsets.only(bottom: Bosluk.m), child: w),
        if (hata != null || onizleme != null)
          Card(
            color: hata != null ? cs.errorContainer : cs.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(Bosluk.l),
              child: Text(hata ?? onizleme!, style: TextStyle(color: hata != null ? cs.onErrorContainer : cs.onSecondaryContainer)),
            ),
          ),
        const SizedBox(height: Bosluk.l),
        FilledButton.icon(
          onPressed: hata != null || uygula == null
              ? null
              : () {
                  final r = uygula!();
                  if (r == null) return;
                  geriAlinabilir(context, r.$2, _depo.uygula(r.$1));
                  Navigator.pop(context);
                },
          icon: const Icon(Icons.check),
          label: const Text('Uygula'),
        ),
        const SizedBox(height: Bosluk.s),
        Text('Uyguladıktan sonra çıkan "Geri al" ile eski hâle dönebilirsin.',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ]),
    );
  }
}

Widget _sutunSec(String baslik, List<String> sutunlar, String? secili, ValueChanged<String> degisti) =>
    DropdownButtonFormField<String>(
      isExpanded: true, // uzun sütun adları dar ekranda taşmasın
      key: ValueKey('$baslik/${sutunlar.join(',')}'),
      initialValue: secili,
      decoration: InputDecoration(labelText: baslik),
      items: [for (final s in sutunlar) DropdownMenuItem(value: s, child: Text(s))],
      onChanged: (v) => degisti(v!),
    );

Widget _segment<T>(Map<T, String> secenekler, T secili, ValueChanged<T> degisti) => SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [for (final MapEntry(:key, :value) in secenekler.entries) ButtonSegment(value: key, label: Text(value))],
      selected: {secili},
      onSelectionChanged: (s) => degisti(s.first),
    );

List<String> get _sayisalSutunlar => [for (final MapEntry(:key, :value) in _depo.veri.entries) if (sayisalMi(value)) key];

// ---------- eksik veri ----------

class _EksikVeri extends StatefulWidget {
  const _EksikVeri();
  @override
  State<_EksikVeri> createState() => _EksikVeriState();
}

class _EksikVeriState extends State<_EksikVeri> {
  var _sil = true;
  late final Set<String> _sutunlar = {for (final e in eksikSayilari(_depo.veri).entries) if (e.value > 0) e.key};
  late String? _doldurulan = _sutunlar.firstOrNull;
  var _yontem = Doldurma.ortalama;

  @override
  Widget build(BuildContext context) {
    final veri = _depo.veri, sayilar = eksikSayilari(veri), n = satirSayisi(veri);
    final eksikli = [for (final e in sayilar.entries) if (e.value > 0) e.key];
    String? onizleme, hata;
    (Veri, String)? Function()? uygula;
    if (eksikli.isEmpty) {
      onizleme = 'Hiçbir sütunda eksik değer yok.';
    } else if (_sil) {
      final yeni = eksikSatirlariSil(veri, _sutunlar);
      final silinen = n - satirSayisi(yeni);
      onizleme = _sutunlar.isEmpty ? 'Sütun seç.' : '$silinen satır silinecek, ${n - silinen} satır kalacak.';
      if (silinen > 0) uygula = () => (yeni, '$silinen eksik satır silindi');
    } else {
      try {
        final r = eksikDoldur(veri, _doldurulan!, _yontem);
        onizleme = '$_doldurulan sütunundaki ${sayilar[_doldurulan]} eksik değer ${_goster(r.deger)} ile doldurulacak.';
        uygula = () => (r.veri, '$_doldurulan: ${sayilar[_doldurulan]} eksik değer dolduruldu');
      } on FormatException catch (e) {
        hata = e.message;
      }
    }
    return _Iskelet(
      baslik: 'Eksik veri',
      onizleme: onizleme,
      hata: hata,
      uygula: uygula,
      form: [
        Text('Eksik değer sayıları: ${[for (final e in sayilar.entries) '${e.key} ${e.value}'].join(' · ')}'),
        if (eksikli.isNotEmpty) ...[
          _segment({true: 'Satırları sil', false: 'Doldur'}, _sil, (v) => setState(() => _sil = v)),
          if (_sil)
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Bu sütunlarda eksik olan satırlar', border: InputBorder.none),
              child: Wrap(spacing: Bosluk.s, children: [
                for (final s in veri.keys)
                  FilterChip(
                    label: Text(s),
                    selected: _sutunlar.contains(s),
                    onSelected: (v) => setState(() => v ? _sutunlar.add(s) : _sutunlar.remove(s)),
                  ),
              ]),
            )
          else ...[
            _sutunSec('Sütun', eksikli, _doldurulan, (v) => setState(() => _doldurulan = v)),
            DropdownButtonFormField<Doldurma>(
              isExpanded: true,
              initialValue: _yontem,
              decoration: const InputDecoration(labelText: 'Doldurma yöntemi'),
              items: [for (final d in Doldurma.values) DropdownMenuItem(value: d, child: Text(d.ad))],
              onChanged: (v) => setState(() => _yontem = v!),
            ),
            Text('Doldurma varyansı küçültür ve ilişkileri zayıflatır; eksik oranı yüksekse sonuçları dikkatle yorumla.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ],
    );
  }
}

// ---------- aykırı değer ----------

class _Aykiri extends StatefulWidget {
  const _Aykiri();
  @override
  State<_Aykiri> createState() => _AykiriState();
}

class _AykiriState extends State<_Aykiri> {
  late String? _sutun = _sayisalSutunlar.firstOrNull;
  var _k = 1.5;
  var _sil = false;

  @override
  Widget build(BuildContext context) {
    final sutunlar = _sayisalSutunlar;
    String? onizleme, hata;
    (Veri, String)? Function()? uygula;
    if (_sutun == null) {
      hata = 'Sayısal sütun yok.';
    } else {
      try {
        final a = aykirilar(_depo.veri, _sutun!, k: _k);
        final degerler = [for (final i in a.satirlar) '${i + 1}. satır: ${_goster(_depo.veri[_sutun]![i])}'];
        onizleme = 'Sınırlar: ${SonucEkrani.bicim(a.alt)} – ${SonucEkrani.bicim(a.ust)}\n'
            '${a.satirlar.isEmpty ? 'Aykırı değer yok.' : '${a.satirlar.length} aykırı değer:\n${degerler.take(20).join('\n')}${degerler.length > 20 ? '\n…' : ''}'}';
        if (a.satirlar.isNotEmpty) {
          final s = a.satirlar.toSet();
          uygula = () => _sil
              ? (satirlariSil(_depo.veri, s), '${s.length} aykırı satır silindi')
              : (eksikYap(_depo.veri, _sutun!, s), '$_sutun: ${s.length} aykırı değer eksik yapıldı');
        }
      } on FormatException catch (e) {
        hata = e.message;
      }
    }
    return _Iskelet(
      baslik: 'Aykırı değerler',
      onizleme: onizleme,
      hata: hata,
      uygula: uygula,
      form: [
        if (sutunlar.isNotEmpty) _sutunSec('Sütun', sutunlar, _sutun, (v) => setState(() => _sutun = v)),
        _segment({1.5: 'Ilımlı (1,5 × IQR)', 3.0: 'Uç (3 × IQR)'}, _k, (v) => setState(() => _k = v)),
        _segment({false: 'Eksik yap', true: 'Satırı sil'}, _sil, (v) => setState(() => _sil = v)),
        Text('Aykırı değer her zaman hata değildir; silmeden önce verinin nereden geldiğini kontrol et.',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

// ---------- filtre ----------

class _Filtre extends StatefulWidget {
  const _Filtre();
  @override
  State<_Filtre> createState() => _FiltreState();
}

class _FiltreState extends State<_Filtre> {
  late String? _sutun = _depo.veri.keys.firstOrNull;
  Kosul _kosul = Kosul.esit;
  final _deger = TextEditingController();

  @override
  void dispose() {
    _deger.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final veri = _depo.veri;
    final sayisal = _sutun != null && sayisalMi(veri[_sutun]!);
    final kosullar = [for (final k in Kosul.values) if (sayisal ? k != Kosul.icerir : !k.sayisalGerekir) k];
    if (!kosullar.contains(_kosul)) _kosul = Kosul.esit;
    String? onizleme, hata;
    (Veri, String)? Function()? uygula;
    if (_sutun != null && _deger.text.trim().isNotEmpty) {
      try {
        final yeni = filtrele(veri, _sutun!, _kosul, _deger.text.trim());
        final n = satirSayisi(veri), kalan = satirSayisi(yeni);
        onizleme = '$n satırdan $kalan satır kalacak, ${n - kalan} satır silinecek.'
            '${n - kalan > 0 ? '\nEksik değerli satırlar koşulu sağlamaz.' : ''}';
        if (kalan < n) uygula = () => (yeni, 'Filtre uygulandı: $kalan satır kaldı');
      } on FormatException catch (e) {
        hata = e.message;
      }
    }
    return _Iskelet(
      baslik: 'Filtrele',
      onizleme: onizleme ?? (hata == null ? 'Bir değer yaz.' : null),
      hata: hata,
      uygula: uygula,
      form: [
        _sutunSec('Sütun', veri.keys.toList(), _sutun, (v) => setState(() => _sutun = v)),
        Row(children: [
          SizedBox(
            width: 120,
            child: DropdownButtonFormField<Kosul>(
              isExpanded: true,
              key: ValueKey(kosullar.length),
              initialValue: _kosul,
              decoration: const InputDecoration(labelText: 'Koşul'),
              items: [for (final k in kosullar) DropdownMenuItem(value: k, child: Text(k.simge))],
              onChanged: (v) => setState(() => _kosul = v!),
            ),
          ),
          const SizedBox(width: Bosluk.m),
          Expanded(
            child: TextField(
              controller: _deger,
              decoration: const InputDecoration(labelText: 'Değer'),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ]),
      ],
    );
  }
}

// ---------- sıralama ----------

class _Sirala extends StatefulWidget {
  const _Sirala();
  @override
  State<_Sirala> createState() => _SiralaState();
}

class _SiralaState extends State<_Sirala> {
  late String? _sutun = _depo.veri.keys.firstOrNull;
  var _artan = true;

  @override
  Widget build(BuildContext context) => _Iskelet(
        baslik: 'Sırala',
        onizleme: _sutun == null
            ? null
            : 'Tüm satırlar $_sutun sütununa göre ${_artan ? 'küçükten büyüğe' : 'büyükten küçüğe'} sıralanacak; eksikler sonda.',
        uygula: _sutun == null ? null : () => (sirala(_depo.veri, _sutun!, artan: _artan), '$_sutun sütununa göre sıralandı'),
        form: [
          _sutunSec('Sütun', _depo.veri.keys.toList(), _sutun, (v) => setState(() => _sutun = v)),
          _segment({true: 'Artan', false: 'Azalan'}, _artan, (v) => setState(() => _artan = v)),
        ],
      );
}

// ---------- dönüştürme ----------

class _Donustur extends StatefulWidget {
  const _Donustur();
  @override
  State<_Donustur> createState() => _DonusturState();
}

class _DonusturState extends State<_Donustur> {
  var _tek = true;
  late String? _a = _sayisalSutunlar.firstOrNull;
  late String? _b = _sayisalSutunlar.length > 1 ? _sayisalSutunlar[1] : _a;
  var _donusum = Donusum.ln;
  var _islem = Islem.topla;
  final _ad = TextEditingController();

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  String get _onerilenAd => _tek
      ? switch (_donusum) {
          Donusum.z => 'z_$_a',
          Donusum.sira => 'sira_$_a',
          Donusum.merkez => '${_a}_merkez',
          _ => _donusum.ad.replaceAll('x', _a ?? ''),
        }
      : '$_a ${_islem.simge} $_b';

  @override
  Widget build(BuildContext context) {
    final sutunlar = _sayisalSutunlar;
    final ad = _ad.text.trim().isEmpty ? _onerilenAd : _ad.text.trim();
    String? onizleme, hata;
    (Veri, String)? Function()? uygula;
    if (_a == null) {
      hata = 'Sayısal sütun yok.';
    } else if (ad.isEmpty) {
      hata = 'Yeni sütuna bir ad ver.';
    } else if (_depo.veri.containsKey(ad)) {
      hata = '"$ad" adında bir sütun zaten var.';
    } else {
      try {
        final List<dynamic> degerler;
        var not = '';
        if (_tek) {
          final r = donustur(_depo.veri[_a]!, _donusum);
          degerler = r.degerler;
          if (r.tanimsiz > 0) not = '\n${r.tanimsiz} değer için sonuç tanımsız; eksik olacak.';
        } else {
          degerler = birlestir(_depo.veri, _a!, _islem, _b!);
        }
        onizleme = 'İlk değerler: ${degerler.take(6).map(_goster).join(', ')}${degerler.length > 6 ? ' …' : ''}$not';
        uygula = () => ({...hizala(_depo.veri), ad: degerler}, '"$ad" sütunu eklendi');
      } on FormatException catch (e) {
        hata = e.message;
      }
    }
    return _Iskelet(
      baslik: 'Dönüştür / hesapla',
      onizleme: onizleme,
      hata: hata,
      uygula: uygula,
      form: [
        _segment({true: 'Tek sütun', false: 'İki sütun'}, _tek, (v) => setState(() => _tek = v)),
        if (sutunlar.isNotEmpty) ...[
          _sutunSec(_tek ? 'Sütun' : '1. sütun', sutunlar, _a, (v) => setState(() => _a = v)),
          if (_tek)
            DropdownButtonFormField<Donusum>(
              isExpanded: true,
              initialValue: _donusum,
              decoration: const InputDecoration(labelText: 'Dönüşüm'),
              items: [for (final d in Donusum.values) DropdownMenuItem(value: d, child: Text(d.ad))],
              onChanged: (v) => setState(() => _donusum = v!),
            )
          else ...[
            _segment({for (final i in Islem.values) i: i.simge}, _islem, (v) => setState(() => _islem = v)),
            _sutunSec('2. sütun', sutunlar, _b, (v) => setState(() => _b = v)),
          ],
        ],
        TextField(
          controller: _ad,
          decoration: InputDecoration(labelText: 'Yeni sütunun adı', hintText: _onerilenAd, helperText: 'Boş bırakırsan önerilen ad kullanılır'),
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}

// ---------- değişken türü ----------

class _Tur extends StatefulWidget {
  const _Tur();
  @override
  State<_Tur> createState() => _TurState();
}

class _TurState extends State<_Tur> {
  late String? _sutun = _depo.veri.keys.firstOrNull;

  @override
  Widget build(BuildContext context) {
    final s = _sutun == null ? null : _depo.veri[_sutun]!;
    final sayisal = s != null && sayisalMi(s);
    String? onizleme;
    (Veri, String)? Function()? uygula;
    if (s != null) {
      if (sayisal) {
        onizleme = '$_sutun şu an sayısal. Kategorik yapınca sayılar etiket olarak kullanılır (ör. grup kodları 1, 2, 3); '
            'ortalama gibi sayısal analizlerde kullanılamaz.';
        uygula = () => ({..._depo.veri, _sutun!: metneCevir(s)}, '$_sutun kategorik yapıldı');
      } else {
        final r = sayiyaCevir(s);
        onizleme = '$_sutun şu an kategorik/metin. Sayısal yapınca'
            '${r.cevrilemeyen == 0 ? ' tüm değerler sayıya çevrilecek.' : ' sayıya çevrilemeyen ${r.cevrilemeyen} değer eksik olacak.'}';
        uygula = () => ({..._depo.veri, _sutun!: r.degerler}, '$_sutun sayısal yapıldı');
      }
    }
    return _Iskelet(
      baslik: 'Değişken türü',
      onizleme: onizleme,
      uygula: uygula,
      form: [
        _sutunSec('Sütun', _depo.veri.keys.toList(), _sutun, (v) => setState(() => _sutun = v)),
        if (s != null) Text('Dönüşüm: ${sayisal ? 'Sayısal → Kategorik' : 'Kategorik → Sayısal'}'),
      ],
    );
  }
}
