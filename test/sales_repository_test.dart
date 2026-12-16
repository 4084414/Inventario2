import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Sale.fromJson decodes the sale and its total including VAT', () {
    final sale = Sale.fromJson({
      'id': 'V-001',
      'date': '2026-01-08',
      'category': 'Ropa',
      'netAmount': 100,
      'vatAmount': 21,
    });

    expect(sale.id, 'V-001');
    expect(sale.date, DateTime(2026, 1, 8));
    expect(sale.category, 'Ropa');
    expect(sale.totalWithVat, 121);
  });

  test('Sale.fromJson rejects malformed sales', () {
    expect(
      () => Sale.fromJson({
        'id': 'V-001',
        'date': 'not-a-date',
        'category': 'Ropa',
        'netAmount': 100,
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
    await tester.pumpWidget(
      MaterialApp(
        home: SalesReportScreen(
          repository: _FakeSalesRepository([
            Sale(
              id: 'V-001',
              date: DateTime(2026, 1, 8),
              category: 'Ropa',
              netAmount: 100,
              vatAmount: 21,
            ),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ropa'), findsOneWidget);
    expect(find.text('121.00 €'), findsOneWidget);
  });

  test('period filter includes the full end date', () {
    final sales = [
      Sale(
        id: 'V-start',
        date: DateTime(2026, 3, 1),
        category: 'Ropa',
        netAmount: 10,
        vatAmount: 2.1,
      ),
      Sale(
        id: 'V-end',
        date: DateTime(2026, 3, 31, 18, 30),
        category: 'Ropa',
        netAmount: 20,
        vatAmount: 4.2,
      ),
      Sale(
        id: 'V-after',
        date: DateTime(2026, 4, 1),
        category: 'Ropa',
        netAmount: 30,
        vatAmount: 6.3,
      ),
    ];

    final filtered = filterSalesByPeriod(
      sales,
      DateTimeRange(start: DateTime(2026, 3, 1), end: DateTime(2026, 3, 31)),
    );

    expect(filtered.map((sale) => sale.id), ['V-start', 'V-end']);
  });

  test('sales PDF uses its selected period as the template subtitle', () async {
    await initializeDateFormatting('es_ES');
    final report = SalesReport(
      sales: const [],
      periodLabel: 'Periodo: 1 mar 2026 – 31 mar 2026',
    );

    expect(report.subtitle, 'Periodo: 1 mar 2026 – 31 mar 2026');
    final pdf = await report.generatePdf();
    expect(String.fromCharCodes(pdf.take(4)), '%PDF');
  });
}
