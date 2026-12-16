import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/sale.dart';
import 'report_template.dart';

class SalesCategoryGroup {
  SalesCategoryGroup({required this.category, required List<Sale> lines})
    : lines = List<Sale>.unmodifiable(lines);

  final String category;
  final List<Sale> lines;

  int get lineCount => lines.length;
  int get units => lines.fold(0, (total, sale) => total + sale.units);
  double get amount => lines.fold(0, (total, sale) => total + sale.amount);
  double get vatAmount =>
      lines.fold(0, (total, sale) => total + sale.vatAmount);
  double get totalWithVat => amount + vatAmount;
}

class SalesReportTotals {
  const SalesReportTotals({
    required this.categoryCount,
    required this.lineCount,
    required this.units,
    required this.taxableBase,
    required this.vatAmount,
  });

  factory SalesReportTotals.fromSales(List<Sale> sales) {
    return SalesReportTotals(
      categoryCount: sales.map((sale) => sale.category).toSet().length,
      lineCount: sales.length,
      units: sales.fold(0, (total, sale) => total + sale.units),
      taxableBase: sales.fold(0, (total, sale) => total + sale.amount),
      vatAmount: sales.fold(0, (total, sale) => total + sale.vatAmount),
    );
  }

  final int categoryCount;
  final int lineCount;
  final int units;
  final double taxableBase;
  final double vatAmount;

  double get totalWithVat => taxableBase + vatAmount;
}

List<double> roundedYAxisTicks(double maximum) {
  if (!maximum.isFinite) {
    throw ArgumentError.value(maximum, 'maximum', 'must be finite');
  }
  if (maximum <= 0) return const [0, 1];

  final rawStep = maximum / 5;
  final magnitude = math
      .pow(10, (math.log(rawStep) / math.ln10).floor())
      .toDouble();
  final normalizedStep = rawStep / magnitude;
  final stepFactor = normalizedStep <= 1
      ? 1
      : normalizedStep <= 2
      ? 2
      : normalizedStep <= 5
      ? 5
      : 10;
  final step = magnitude * stepFactor;
  final intervals = (maximum / step).ceil();

  return List<double>.generate(
    intervals + 1,
    (index) => (index * step).toDouble(),
  );
}

List<SalesCategoryGroup> groupSalesByCategory(List<Sale> sales) {
  final salesByCategory = <String, List<Sale>>{};
  for (final sale in sales) {
    salesByCategory.putIfAbsent(sale.category, () => []).add(sale);
  }

  final groups = salesByCategory.entries.map((entry) {
    final lines = entry.value..sort((a, b) => a.date.compareTo(b.date));
    return SalesCategoryGroup(category: entry.key, lines: lines);
  }).toList();
  groups.sort((a, b) {
    final amountOrder = b.amount.compareTo(a.amount);
    if (amountOrder != 0) return amountOrder;
    return a.category.toLowerCase().compareTo(b.category.toLowerCase());
  });
  return groups;
}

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
    final groups = groupSalesByCategory(sales);

    final totals = SalesReportTotals.fromSales(sales);
    final maximumAmount = groups.fold<double>(
      0,
      (maximum, group) => math.max(maximum, group.amount),
    );
    final categories = groups.map((group) => group.category).toList();

    return [
      if (sales.isEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 12),
          child: pw.Text('No hay ventas en el periodo seleccionado.'),
        )
      else ...[
        pw.Text(
          'Importe por categoría',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
        ),
        pw.SizedBox(
          height: 220,
          child: pw.Chart(
            grid: pw.CartesianGrid(
              xAxis: pw.FixedAxis<int>(
                List<int>.generate(categories.length + 2, (index) => index),
                format: (value) {
                  final categoryIndex = value.toInt() - 1;
                  if (categoryIndex < 0 || categoryIndex >= categories.length) {
                    return '';
                  }
                  return categories[categoryIndex];
                },
                textStyle: const pw.TextStyle(fontSize: 8),
              ),
              yAxis: pw.FixedAxis<double>(
                roundedYAxisTicks(maximumAmount),
                format: (value) => currencyFormat.format(value),
                textStyle: const pw.TextStyle(fontSize: 8),
                divisions: true,
                divisionsColor: PdfColors.grey300,
              ),
            ),
            datasets: [
              pw.BarDataSet<pw.PointChartValue>(
                data: [
                  for (var index = 0; index < groups.length; index++)
                    pw.PointChartValue(
                      (index + 1).toDouble(),
                      groups[index].amount,
                    ),
                ],
                color: PdfColors.blueGrey700,
                width: 16,
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        for (final group in groups) ...[
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  group.category,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                pw.Text(
                  'Importe: ${currencyFormat.format(group.amount)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Fecha',
              'Cliente',
              'Producto',
              'Unidades',
              'Precio',
              'Importe',
            ],
            data: group.lines
                .map(
                  (sale) => [
                    DateFormat('dd/MM/yyyy', 'es_ES').format(sale.date),
                    sale.customer,
                    sale.product,
                    '${sale.units}',
                    currencyFormat.format(sale.unitPrice),
                    currencyFormat.format(sale.amount),
                  ],
                )
                .toList(),
            headerCount: 1,
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey800,
            ),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellAlignments: const {
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
            },
            columnWidths: const {
              0: pw.FlexColumnWidth(1.05),
              1: pw.FlexColumnWidth(1.25),
              2: pw.FlexColumnWidth(1.35),
              3: pw.FlexColumnWidth(0.75),
              4: pw.FlexColumnWidth(1.05),
              5: pw.FlexColumnWidth(1.05),
            },
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 6),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Subtotal: ${group.lineCount} líneas · ${group.units} unidades',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 8,
                  ),
                ),
                pw.Text(
                  'Importe ${currencyFormat.format(group.amount)}'
                  ' · IVA ${currencyFormat.format(group.vatAmount)}'
                  ' · Total con IVA ${currencyFormat.format(group.totalWithVat)}',
                  style: const pw.TextStyle(fontSize: 7.5),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
        ],
      ],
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
            pw.Text('Número de categorías: ${totals.categoryCount}'),
            pw.Text('Número de líneas: ${totals.lineCount}'),
            pw.Text('Unidades totales: ${totals.units}'),
            pw.Text(
              'Base imponible: ${currencyFormat.format(totals.taxableBase)}',
            ),
            pw.Text('IVA (21 %): ${currencyFormat.format(totals.vatAmount)}'),
            pw.Text(
              'Total con IVA: ${currencyFormat.format(totals.totalWithVat)}',
            ),
          ],
        ),
      ),
    ];
  }
}
