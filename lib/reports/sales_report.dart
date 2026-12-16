import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/sale.dart';
import 'report_template.dart';

class SalesReport extends ReportTemplate {
  SalesReport({required this.sales, required this.periodLabel});

  final List<Sale> sales;
  final String periodLabel;

  @override
  String get title => 'Informe de ventas';

  @override
  String get subtitle => periodLabel;

  @override
  List<pw.Widget> buildContent() {
    final currencyFormat = NumberFormat.currency(
      locale: 'es_ES',
      symbol: '€',
      decimalDigits: 2,
      customPattern: '#,##0.00 ¤',
    );
    final salesByCategory = <String, List<Sale>>{};
    for (final sale in sales) {
      salesByCategory.putIfAbsent(sale.category, () => []).add(sale);
    }

    final categories = salesByCategory.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final rows = categories.map((category) {
      final categorySales = salesByCategory[category]!;
      final netAmount = categorySales.fold<double>(
        0,
        (total, sale) => total + sale.netAmount,
      );
      final vatAmount = categorySales.fold<double>(
        0,
        (total, sale) => total + sale.vatAmount,
      );
      return [
        category,
        '${categorySales.length}',
        currencyFormat.format(netAmount),
        currencyFormat.format(vatAmount),
        currencyFormat.format(netAmount + vatAmount),
      ];
    }).toList();

    final totalNet = sales.fold<double>(
      0,
      (total, sale) => total + sale.netAmount,
    );
    final totalVat = sales.fold<double>(
      0,
      (total, sale) => total + sale.vatAmount,
    );

    return [
      if (sales.isEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 12),
          child: pw.Text('No hay ventas en el periodo seleccionado.'),
        )
      else
        pw.TableHelper.fromTextArray(
          headers: const [
            'Categoría',
            'Ventas',
            'Base imponible',
            'IVA',
            'Total con IVA',
          ],
          data: rows,
          headerCount: 1,
          headerDecoration: const pw.BoxDecoration(
            color: PdfColors.blueGrey800,
          ),
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: const {
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
          },
        ),
      pw.SizedBox(height: 12),
      pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          border: pw.Border.all(color: PdfColors.grey400),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Resumen',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
            ),
            pw.Text('Número de ventas: ${sales.length}'),
            pw.Text('Base imponible: ${currencyFormat.format(totalNet)}'),
            pw.Text('IVA: ${currencyFormat.format(totalVat)}'),
            pw.Text(
              'Total con IVA: ${currencyFormat.format(totalNet + totalVat)}',
            ),
          ],
        ),
      ),
    ];
  }
}
