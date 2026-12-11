import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../cekirdek/ayarlar/tercihler.dart';
import '../../cekirdek/bilesenler/bolum_basligi.dart';
import '../../cekirdek/bilesenler/durumlar.dart';
import '../../cekirdek/rapor/apa.dart';
import '../../cekirdek/rapor/rapor_belgesi.dart';
import '../../cekirdek/tasarim/tokenlar.dart';
import '../../kabuk.dart';

const raporRengi = Color(0xFF475569);

/// Akademik Rapor Merkezi: analiz geçmişinden seçilen sonuçları APA 7 düzeninde tek rapora toplar.
/// Rapor cihazda üretilir; PDF kullanıcının seçtiği yere kaydedilir, hiçbir yere gönderilmez.
class RaporMerkezi extends StatefulWidget {
  const RaporMerkezi({super.key});

  @override
  State<RaporMerkezi> createState() => _RaporMerkeziState();
}

class _RaporMerkeziState extends State<RaporMerkezi> {
  final _baslik = TextEditingController(text: 'Bulgular');

  /// Seçilmeyenler; yeni analizler varsayılan olarak rapora girer.
  final _disarida = <GecmisKaydi>{};
  var _kaydediliyor = false;

  @override
  void dispose() {
    _baslik.dispose();
    super.dispose();
  }

  /// Rapora girebilen kayıtlar, eskiden yeniye (rapor analiz sırasıyla okunur).
  List<GecmisKaydi> get _uygun => Tercihler.ornek.gecmis.where((g) => g.rapor != null).toList().reversed.toList();

  List<ApaRaporu> get _secilenler =>
      [for (final g in _uygun) if (!_disarida.contains(g)) ApaRaporu.fromJson(g.rapor!)];

  String get _baslikMetni => _baslik.text.trim().isEmpty ? 'Bulgular' : _baslik.text.trim();

  Future<void> _kopyala() async {
    await Clipboard.setData(ClipboardData(text: raporMetni(_baslikMetni, _secilenler)));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rapor metni kopyalandı')));
  }

  Future<void> _pdf() async {
    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _kaydediliyor = true);
    try {
      final bayt = await raporPdf(_baslikMetni, _secilenler);
      final ad = '${_baslikMetni.replaceAll(RegExp(r'[^\wçğıöşüÇĞİÖŞÜ-]+'), '_')}.pdf';
      final yer = await FilePicker.saveFile(fileName: ad, bytes: bayt, mimeType: 'application/pdf');
      if (yer != null) mesajci.showSnackBar(SnackBar(content: Text('$ad kaydedildi')));
    } catch (e) {
      mesajci.showSnackBar(SnackBar(content: Text('PDF oluşturulamadı: $e')));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Tercihler.ornek,
      builder: (context, _) {
        final uygun = _uygun;
        final secilenler = _secilenler;
        final bos = secilenler.isEmpty;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Akademik Rapor Merkezi'),
            actions: [
              IconButton(
                tooltip: 'Metni kopyala',
                onPressed: bos ? null : _kopyala,
                icon: const Icon(Icons.copy_outlined),
              ),
              Padding(
                padding: const EdgeInsets.only(right: Bosluk.s),
                child: FilledButton.icon(
                  onPressed: bos || _kaydediliyor ? null : _pdf,
                  icon: _kaydediliyor
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF'),
                ),
              ),
            ],
          ),
          body: uygun.isEmpty
              ? BosDurum(
                  ikon: Icons.description_outlined,
                  baslik: 'Rapora eklenecek analiz yok',
                  aciklama: 'Analiz Merkezi\'nde çalıştırdığın her analiz APA 7 düzeninde buraya gelir.',
                  eylem: FilledButton(
                    onPressed: () {
                      Navigator.popUntil(context, (r) => r.isFirst);
                      Kabuk.sekme.value = Sekme.analiz.index;
                    },
                    child: const Text('Analize başla'),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: ListView(padding: const EdgeInsets.all(Bosluk.l), children: [
                      TextField(
                        controller: _baslik,
                        decoration: const InputDecoration(labelText: 'Rapor başlığı'),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: Bosluk.l),
                      BolumBasligi('BÖLÜMLER (${secilenler.length} / ${uygun.length})'),
                      Card(
                        child: Column(children: [
                          for (final g in uygun)
                            CheckboxListTile(
                              value: !_disarida.contains(g),
                              onChanged: (v) => setState(() => v! ? _disarida.remove(g) : _disarida.add(g)),
                              title: Text(g.baslik),
                              subtitle: Text(_zaman(g.zaman)),
                            ),
                        ]),
                      ),
                      if (Tercihler.ornek.gecmis.length > uygun.length)
                        Padding(
                          padding: const EdgeInsets.only(top: Bosluk.xs),
                          child: Text(
                            '${Tercihler.ornek.gecmis.length - uygun.length} eski kayıt rapor özelliğinden önce oluşturulduğu için '
                            'listede yok; o analizleri yeniden çalıştırabilirsin.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      const SizedBox(height: Bosluk.l),
                      const BolumBasligi('ÖNİZLEME'),
                      if (bos)
                        const BosDurum(ikon: Icons.checklist, baslik: 'En az bir bölüm seç')
                      else
                        _Onizleme(baslik: _baslikMetni, bolumler: secilenler),
                      const SizedBox(height: Bosluk.s),
                      Text(
                        'Metinler sonuçlardan otomatik üretilir. Değişken adlarını, yorumları ve bağlamı yayımlamadan önce '
                        'kendin düzenle; APA\'da istatistik simgeleri (M, SS, t, p) italik yazılır.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ]),
                  ),
                ),
        );
      },
    );
  }
}

String _zaman(DateTime z) =>
    '${z.day.toString().padLeft(2, '0')}.${z.month.toString().padLeft(2, '0')}.${z.year} '
    '${z.hour.toString().padLeft(2, '0')}:${z.minute.toString().padLeft(2, '0')}';

/// Kâğıt görünümünde önizleme: açık zemin, APA tablo çizgileri (yalnız yatay).
class _Onizleme extends StatelessWidget {
  final String baslik;
  final List<ApaRaporu> bolumler;
  const _Onizleme({required this.baslik, required this.bolumler});

  @override
  Widget build(BuildContext context) {
    const yazi = Color(0xFF1F2328);
    final tt = Theme.of(context).textTheme.apply(bodyColor: yazi, displayColor: yazi);
    var no = 0;
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(Bosluk.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Text(baslik, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
          for (final r in bolumler) ...() {
            final tNo = r.tablo == null ? 0 : ++no;
            return [
              const SizedBox(height: Bosluk.l),
              Text(r.baslik, style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: Bosluk.xs),
              SelectableText(r.metinNo(tNo), style: tt.bodyMedium?.copyWith(height: 1.5)),
              if (r.tablo case final t?) ...[
                const SizedBox(height: Bosluk.m),
                Text('Tablo $tNo', style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(t.baslik, style: tt.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                const SizedBox(height: Bosluk.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 32,
                    dataRowMinHeight: 28,
                    dataRowMaxHeight: 32,
                    columnSpacing: Bosluk.l,
                    horizontalMargin: 0,
                    headingTextStyle: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    dataTextStyle: tt.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    border: const TableBorder(
                      top: BorderSide(color: yazi),
                      bottom: BorderSide(color: yazi),
                      horizontalInside: BorderSide.none,
                    ),
                    dividerThickness: 1,
                    columns: [
                      for (final (i, s) in t.sutunlar.indexed) DataColumn(label: Text(s), numeric: i > 0),
                    ],
                    rows: [
                      for (final s in t.satirlar) DataRow(cells: [for (final h in s) DataCell(Text(h))]),
                    ],
                  ),
                ),
                if (t.not != null) ...[
                  const SizedBox(height: Bosluk.xs),
                  Text('Not. ${t.not}', style: tt.bodySmall),
                ],
              ],
            ];
          }(),
        ]),
      ),
    );
  }
}
