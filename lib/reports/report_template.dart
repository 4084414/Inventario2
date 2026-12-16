import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

abstract class ReportTemplate {
  String get title;
  String get subtitle;

  List<pw.Widget> buildContent();

  Future<Uint8List> generatePdf() async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );
    final generatedAt = DateFormat(
      "d 'de' MMMM 'de' y, HH:mm",
      'es_ES',
    ).format(DateTime.now());
    final document = pw.Document();

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 28, 36, 36),
        maxPages: 1000,
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        header: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    title,
                    style: pw.TextStyle(font: boldFont, fontSize: 16),
                  ),
                ),
                pw.Text(
                  'Generado: $generatedAt',
                  style: pw.TextStyle(font: regularFont, fontSize: 9),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(subtitle, style: pw.TextStyle(font: regularFont)),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: pw.TextStyle(font: regularFont, fontSize: 9),
          ),
        ),
        build: (_) => buildContent(),
      ),
    );

    return document.save();
  }
}
