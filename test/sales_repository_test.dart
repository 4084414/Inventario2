import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:printing/printing.dart';
import 'package:almacenactividad1/models/sale.dart';
import 'package:almacenactividad1/repositories/asset_sales_repository.dart';
import 'package:almacenactividad1/repositories/sales_repository.dart';
import 'package:almacenactividad1/reports/sales_report.dart';
import 'package:almacenactividad1/screens/sales_report_screen.dart';

class _FakeSalesRepository implements SalesRepository {
  _FakeSalesRepository(this.sales);

  final List<Sale> sales;

  @override
  Future<List<Sale>> getSales() async => sales;
}

Sale _sale({
  required String id,
  required DateTime date,
  required String category,
  required int units,
  required double unitPrice,
  required double amount,
  required double vatAmount,
}) {
  return Sale(
    id: id,
    date: date,
    category: category,
    customer: 'Cliente $id',
    product: 'Producto $id',
    units: units,
    unitPrice: unitPrice,
    amount: amount,
    vatAmount: vatAmount,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Sale.fromJson decodes the sale and its total including VAT', () {
    final sale = Sale.fromJson({
      'id': 'V-001',
      'date': '2026-01-08',
      'category': 'Ropa',
      'customer': 'Cliente A',
      'product': 'Camiseta',
      'units': 2,
      'unitPrice': 50,
      'amount': 100,
      'vatAmount': 21,
    });

    expect(sale.id, 'V-001');
    expect(sale.date, DateTime(2026, 1, 8));
    expect(sale.category, 'Ropa');
    expect(sale.customer, 'Cliente A');
    expect(sale.product, 'Camiseta');
    expect(sale.units, 2);
    expect(sale.totalWithVat, 121);
  });

  test('Sale.fromJson rejects malformed sales', () {
    expect(
      () => Sale.fromJson({
        'id': 'V-001',
        'date': 'not-a-date',
        'category': 'Ropa',
        'customer': 'Cliente A',
        'product': 'Camiseta',
        'units': 2,
        'unitPrice': 50,
        'amount': 100,
        'vatAmount': 21,
      }),
      throwsFormatException,
    );
  });

  test('Sale.fromJson rejects non-positive units', () {
    expect(
      () => Sale.fromJson({
        'id': 'V-001',
        'date': '2026-01-08',
        'category': 'Ropa',
        'customer': 'Cliente A',
        'product': 'Camiseta',
        'units': 0,
        'unitPrice': 50,
        'amount': 100,
        'vatAmount': 21,
      }),
      throwsFormatException,
    );
  });

  test(
    'AssetSalesRepository loads sales from the bundled JSON asset',
    () async {
      final SalesRepository repository = AssetSalesRepository();

      final sales = await repository.getSales();

      expect(sales, hasLength(9));
      expect(sales.first.category, 'Ropa');
      expect(sales.first.totalWithVat, closeTo(290.4, 0.0001));
    },
  );

  testWidgets('SalesReportScreen receives sales through its repository', (
    tester,
  ) async {
    await initializeDateFormatting('es_ES');
    await tester.pumpWidget(
      MaterialApp(
        home: SalesReportScreen(
          repository: _FakeSalesRepository([
            Sale(
              id: 'V-001',
              date: DateTime(2026, 1, 8),
              category: 'Ropa',
              customer: 'Cliente A',
              product: 'Camiseta',
              units: 2,
              unitPrice: 50,
              amount: 100,
              vatAmount: 21,
            ),
          ]),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(PdfPreview), findsOneWidget);
    expect(find.text('Imprimir PDF'), findsOneWidget);
    expect(find.text('Compartir PDF'), findsOneWidget);
    expect(find.text('Guardar PDF'), findsOneWidget);
  });

  test('chart axis uses rounded ticks that cover the largest category', () {
    final ticks = roundedYAxisTicks(876);

    expect(ticks, [0, 200, 400, 600, 800, 1000]);
    expect(ticks.last, greaterThanOrEqualTo(876));
    expect(roundedYAxisTicks(0), [0, 1]);
  });

  test('sales PDF uses its selected period as the template subtitle', () async {
    await initializeDateFormatting('es_ES');
    final report = SalesReport(
      sales: [
        _sale(
          id: 'V-PDF-1',
          date: DateTime(2026, 3, 10),
          category: 'Ferretería',
          units: 2,
          unitPrice: 50,
          amount: 100,
          vatAmount: 21,
        ),
        _sale(
          id: 'V-PDF-2',
          date: DateTime(2026, 3, 11),
          category: 'Ropa',
          units: 3,
          unitPrice: 40,
          amount: 120,
          vatAmount: 25.2,
        ),
        _sale(
          id: 'V-PDF-3',
          date: DateTime(2026, 3, 12),
          category: 'Limpieza',
          units: 4,
          unitPrice: 10,
          amount: 40,
          vatAmount: 8.4,
        ),
      ],
      periodLabel: 'Periodo: 1 mar 2026 – 31 mar 2026',
    );

    expect(report.subtitle, 'Periodo: 1 mar 2026 – 31 mar 2026');
    final pdf = await report.generatePdf();
    expect(String.fromCharCodes(pdf.take(4)), '%PDF');
  });
}
