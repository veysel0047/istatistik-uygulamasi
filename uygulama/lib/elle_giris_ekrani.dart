import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// "1,5; 2; 3" veya satır satır yazılan değerleri ayırır. Sayıya çevrilebilenleri sayı yapar.
/// Ondalık için virgül veya nokta kullanılabilir; değerleri ayırmak için ; boşluk veya alt satır.
List<dynamic> ayristir(String metin) {
  final parcalar = metin.split(RegExp(r'[;\n\t ]+')).map((s) => s.trim()).where((s) => s.isNotEmpty);
  return parcalar.map<dynamic>((s) => num.tryParse(s.replaceAll(',', '.')) ?? s).toList();
}

/// Elle veri girişi için tam ekran sayfa. Kaydedilince (ad, değerler) döner.
class ElleGirisEkrani extends StatefulWidget {
  final String? ad;
  final List<dynamic>? degerler;
  final Set<String> mevcutAdlar;
  const ElleGirisEkrani({super.key, this.ad, this.degerler, this.mevcutAdlar = const {}});

  @override
  State<ElleGirisEkrani> createState() => _ElleGirisEkraniState();
}

class _ElleGirisEkraniState extends State<ElleGirisEkrani> {
  late final TextEditingController _ad = TextEditingController(text: widget.ad ?? '');
  final _deger = TextEditingController();
  final _toplu = TextEditingController();
  final _degerOdak = FocusNode();
  late final List<dynamic> _liste = [...?widget.degerler?.where((e) => e != null)];
  bool _topluMod = false;
  int? _duzenlenen; // düzenlenen değerin sırası
  String? _adHatasi;

  @override
  void dispose() {
    _ad.dispose();
    _deger.dispose();
    _toplu.dispose();
    _degerOdak.dispose();
    super.dispose();
  }

  void _ekle() {
    final yeni = ayristir(_deger.text);
    if (yeni.isEmpty) return;
    setState(() {
      if (_duzenlenen != null) {
        _liste[_duzenlenen!] = yeni.first;
        _duzenlenen = null;
      } else {
        _liste.addAll(yeni);
      }
      _deger.clear();
    });
    _degerOdak.requestFocus();
  }

  void _topluEkle() {
    final yeni = ayristir(_toplu.text);
    if (yeni.isEmpty) return;
    setState(() {
      _liste.addAll(yeni);
      _toplu.clear();
      _topluMod = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${yeni.length} değer eklendi')));
  }

  void _kaydet() {
    final ad = _ad.text.trim();
    setState(() {
      _adHatasi = ad.isEmpty
          ? 'Sütun adı gerekli'
          : (ad != widget.ad && widget.mevcutAdlar.contains(ad))
              ? 'Bu adda bir sütun zaten var'
              : null;
    });
    if (_adHatasi != null) return;
    // Yazılmış ama eklenmemiş değer varsa onu da al
    if (_deger.text.trim().isNotEmpty) _ekle();
    if (_topluMod && _toplu.text.trim().isNotEmpty) _topluEkle();
    if (_liste.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('En az bir değer ekle')));
      return;
    }
    Navigator.pop(context, (ad, List<dynamic>.from(_liste)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: cs.surfaceContainerLowest,
        title: Text(widget.ad == null ? 'Yeni sütun' : 'Sütunu düzenle'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(onPressed: _kaydet, icon: const Icon(Icons.check, size: 18), label: const Text('Kaydet')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // ---- Sütun adı ----
            _Bolum(
              baslik: 'SÜTUN ADI',
              child: TextField(
                controller: _ad,
                autofocus: widget.ad == null,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _degerOdak.requestFocus(),
                onChanged: (_) => _adHatasi == null ? null : setState(() => _adHatasi = null),
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                decoration: _alan(cs,
                    ipucu: 'ör. Boy, Kilo, Not', ikon: Icons.label_outline, hata: _adHatasi),
              ),
            ),
            const SizedBox(height: 20),

            // ---- Özet kartları ----
            _Ozet(_liste),
            const SizedBox(height: 20),

            // ---- Değer girişi ----
            _Bolum(
              baslik: 'DEĞERLER',
              sag: SegmentedButton<bool>(
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Tek tek'), icon: Icon(Icons.keyboard, size: 16)),
                  ButtonSegment(value: true, label: Text('Toplu'), icon: Icon(Icons.content_paste, size: 16)),
                ],
                selected: {_topluMod},
                onSelectionChanged: (s) => setState(() => _topluMod = s.first),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _topluMod ? _topluGiris(cs) : _tekGiris(cs),
              ),
            ),
            const SizedBox(height: 16),

            // ---- Girilen değerler ----
            if (_liste.isNotEmpty) ...[
              Row(children: [
                Text('${_liste.length} değer', style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => setState(() {
                    _liste.clear();
                    _duzenlenen = null;
                  }),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Tümünü temizle'),
                ),
              ]),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < _liste.length; i++) _degerCipi(i, cs, tt),
              ]),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(children: [
                  Icon(Icons.dataset_outlined, size: 48, color: cs.outlineVariant),
                  const SizedBox(height: 8),
                  Text('Henüz değer yok', style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tekGiris(ColorScheme cs) => Row(
        key: const ValueKey('tek'),
        children: [
          Expanded(
            child: TextField(
              controller: _deger,
              focusNode: _degerOdak,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _ekle(),
              inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\n'))],
              decoration: _alan(cs,
                  ipucu: _duzenlenen != null ? '${_duzenlenen! + 1}. değeri düzenle' : 'Değer yaz, Enter\'a bas',
                  ikon: _duzenlenen != null ? Icons.edit : Icons.add),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 56,
            width: 56,
            child: FilledButton(
              onPressed: _ekle,
              style: FilledButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: Icon(_duzenlenen != null ? Icons.check : Icons.add),
            ),
          ),
        ],
      );

  Widget _topluGiris(ColorScheme cs) => Column(
        key: const ValueKey('toplu'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _toplu,
            minLines: 4,
            maxLines: 8,
            decoration: _alan(cs, ipucu: 'Excel\'den kopyalayıp yapıştır ya da\n12; 15,5; 18 şeklinde yaz'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: _topluEkle,
            icon: const Icon(Icons.playlist_add),
            label: const Text('Değerleri ekle'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
      );

  Widget _degerCipi(int i, ColorScheme cs, TextTheme tt) {
    final secili = _duzenlenen == i;
    final v = _liste[i];
    return Material(
      color: secili ? cs.primaryContainer : cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() {
          _topluMod = false;
          _duzenlenen = i;
          _deger.text = '$v';
          _degerOdak.requestFocus();
        }),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('${i + 1}', style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(width: 8),
            Text('$v', style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()])),
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() {
                _liste.removeAt(i);
                if (_duzenlenen == i) {
                  _duzenlenen = null;
                  _deger.clear();
                }
              }),
              child: Padding(padding: const EdgeInsets.all(4), child: Icon(Icons.close, size: 16, color: cs.onSurfaceVariant)),
            ),
          ]),
        ),
      ),
    );
  }

  static InputDecoration _alan(ColorScheme cs, {required String ipucu, IconData? ikon, String? hata}) {
    OutlineInputBorder kenar(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      hintText: ipucu,
      errorText: hata,
      prefixIcon: ikon == null ? null : Icon(ikon),
      filled: true,
      fillColor: cs.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: kenar(Colors.transparent),
      focusedBorder: kenar(cs.primary, 2),
      errorBorder: kenar(cs.error),
      focusedErrorBorder: kenar(cs.error, 2),
    );
  }
}

class _Bolum extends StatelessWidget {
  final String baslik;
  final Widget child;
  final Widget? sag;
  const _Bolum({required this.baslik, required this.child, this.sag});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Row(children: [
          Text(baslik,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: cs.primary, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const Spacer(),
          ?sag,
        ]),
      ),
      child,
    ]);
  }
}

/// Girilen değerlerin canlı özeti: adet, ortalama, min, maks ve veri türü.
class _Ozet extends StatelessWidget {
  final List<dynamic> liste;
  const _Ozet(this.liste);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sayilar = liste.whereType<num>().map((e) => e.toDouble()).toList();
    final sayisal = liste.isNotEmpty && sayilar.length == liste.length;
    String b(double? v) => v == null ? '–' : (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2));

    final kutular = <(String, String, IconData)>[
      ('Adet', '${liste.length}', Icons.tag),
      if (sayisal) ...[
        ('Ortalama', b(sayilar.reduce((a, c) => a + c) / sayilar.length), Icons.functions),
        ('Min', b(sayilar.reduce(math.min)), Icons.south),
        ('Maks', b(sayilar.reduce(math.max)), Icons.north),
      ] else
        ('Tür', liste.isEmpty ? '–' : 'Kategorik', Icons.category_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [cs.primaryContainer, cs.tertiaryContainer]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(children: [
        for (final (etiket, deger, ikon) in kutular)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Column(children: [
                Icon(ikon, size: 18, color: cs.onPrimaryContainer.withValues(alpha: .7)),
                const SizedBox(height: 4),
                FittedBox(
                  child: Text(deger,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700, color: cs.onPrimaryContainer)),
                ),
                Text(etiket, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onPrimaryContainer.withValues(alpha: .8))),
              ]),
            ),
          ),
      ]),
    );
  }
}
