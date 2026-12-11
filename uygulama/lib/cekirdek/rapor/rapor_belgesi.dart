import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'apa.dart';

/// Raporun düz metni: kopyalanıp kelime işlemciye yapıştırılmak için (tablolar sekmeyle ayrılır).
String raporMetni(String baslik, List<ApaRaporu> bolumler) {
  final b = StringBuffer('$baslik\n');
  var no = 0;
  for (final r in bolumler) {
    final tNo = r.tablo == null ? 0 : ++no;
    b
      ..writeln()
      ..writeln(r.baslik)
      ..writeln(r.metinNo(tNo));
    if (r.tablo case final t?) {
      b
        ..writeln()
        ..writeln('Tablo $tNo')
        ..writeln(t.baslik)
        ..writeln(t.sutunlar.join('\t'));
      for (final s in t.satirlar) {
        b.writeln(s.join('\t'));
      }
      if (t.not != null) b.writeln('Not. ${t.not}');
    }
  }
  return b.toString();
}

/// APA düzeninde A4 PDF. Yazı tipi uygulamayla gelen Inter (Türkçe harfler ve χ, η, ² için).
/// shortcut: Inter'in italik kesimi paketlenmediği için APA'nın italik istediği simgeler (M, SS, t, p)
/// ve tablo başlığı düz yazılır; italik gerekirse Inter-Italic.ttf eklenip burada kullanılmalı.
Future<Uint8List> raporPdf(String baslik, List<ApaRaporu> bolumler) async {
  final normal = pw.Font.ttf(await rootBundle.load('assets/fontlar/Inter-Regular.ttf'));
  final kalin = pw.Font.ttf(await rootBundle.load('assets/fontlar/Inter-Bold.ttf'));
  final tema = pw.ThemeData.withFont(base: normal, bold: kalin).copyWith(
        defaultTextStyle: pw.TextStyle(font: normal, fontBold: kalin, fontSize: 11, lineSpacing: 4),
      );
  final belge = pw.Document(title: baslik, creator: 'İstatistik', theme: tema);
  const cizgi = pw.BorderSide(width: .8);
  var no = 0;
  belge.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(72), // 2,54 cm
    footer: (c) => pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Text('${c.pageNumber}', style: const pw.TextStyle(fontSize: 9)),
    ),
    build: (c) => [
      pw.Center(child: pw.Text(baslik, style: pw.TextStyle(font: kalin, fontSize: 14))),
      pw.SizedBox(height: 16),
      for (final r in bolumler) ...() {
        final tNo = r.tablo == null ? 0 : ++no;
        return [
          pw.Text(r.baslik, style: pw.TextStyle(font: kalin)),
          pw.SizedBox(height: 4),
          pw.Paragraph(text: r.metinNo(tNo), textAlign: pw.TextAlign.justify),
          if (r.tablo case final t?) ...[
            pw.SizedBox(height: 6),
            pw.Text('Tablo $tNo', style: pw.TextStyle(font: kalin)),
            pw.Text(t.baslik),
            pw.SizedBox(height: 4),
            // APA tablosu: dikey çizgi yok; üstte, başlık satırının altında ve en altta yatay çizgi.
            pw.TableHelper.fromTextArray(
              headers: t.sutunlar,
              data: t.satirlar,
              border: const pw.TableBorder(top: cizgi, bottom: cizgi),
              headerDecoration: const pw.BoxDecoration(border: pw.Border(bottom: cizgi)),
              headerStyle: pw.TextStyle(font: normal, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignment: pw.Alignment.centerRight,
              cellAlignments: {0: pw.Alignment.centerLeft},
              headerAlignments: {0: pw.Alignment.centerLeft},
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            ),
            if (t.not != null) ...[
              pw.SizedBox(height: 4),
              pw.Text('Not. ${t.not}', style: const pw.TextStyle(fontSize: 9)),
            ],
          ],
          pw.SizedBox(height: 14),
        ];
      }(),
    ],
  ));
  return belge.save();
}
