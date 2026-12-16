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
    await tester.pumpAndSettle();

    expect(find.text('Ropa'), findsOneWidget);
    expect(find.text('121.00 €'), findsOneWidget);
  });

  test('period filter includes the full end date', () {
    final sales = [
      _sale(
        id: 'V-start',
        date: DateTime(2026, 3, 1),
        category: 'Ropa',
        units: 1,
        unitPrice: 10,
        amount: 10,
        vatAmount: 2.1,
      ),
      _sale(
        id: 'V-end',
        date: DateTime(2026, 3, 31, 18, 30),
        category: 'Ropa',
        units: 1,
        unitPrice: 20,
        amount: 20,
        vatAmount: 4.2,
      ),
      _sale(
        id: 'V-after',
        date: DateTime(2026, 4, 1),
        category: 'Ropa',
        units: 1,
        unitPrice: 30,
        amount: 30,
        vatAmount: 6.3,
      ),
    ];

    final filtered = filterSalesByPeriod(
      sales,
      DateTimeRange(start: DateTime(2026, 3, 1), end: DateTime(2026, 3, 31)),
    );

    expect(filtered.map((sale) => sale.id), ['V-start', 'V-end']);
  });

  test(
    'sales groups sort by descending amount and aggregate line subtotals',
    () {
      final groups = groupSalesByCategory([
        _sale(
          id: 'V-1',
          date: DateTime(2026, 1, 1),
          category: 'Ropa',
          units: 2,
          unitPrice: 50,
          amount: 100,
          vatAmount: 21,
        ),
        _sale(
          id: 'V-2',
          date: DateTime(2026, 1, 2),
          category: 'Ferretería',
          units: 3,
          unitPrice: 80,
          amount: 240,
          vatAmount: 50.4,
        ),
        _sale(
          id: 'V-3',
          date: DateTime(2026, 1, 3),
          category: 'Ropa',
          units: 1,
          unitPrice: 75,
          amount: 75,
          vatAmount: 15.75,
        ),
      ]);

      expect(groups.map((group) => group.category), ['Ferretería', 'Ropa']);
      expect(groups.last.lineCount, 2);
      expect(groups.last.units, 3);
      expect(groups.last.amount, 175);
      expect(groups.last.vatAmount, 36.75);
    },
  );

  test(
    'sales totals include categories, lines, units, base, VAT, and total',
    () {
      final totals = SalesReportTotals.fromSales([
        _sale(
          id: 'V-1',
          date: DateTime(2026, 1, 1),
          category: 'Ropa',
          units: 2,
          unitPrice: 50,
          amount: 100,
          vatAmount: 21,
        ),
        _sale(
          id: 'V-2',
          date: DateTime(2026, 1, 2),
          category: 'Ferretería',
          units: 4,
          unitPrice: 75,
          amount: 300,
          vatAmount: 63,
        ),
      ]);

      expect(totals.categoryCount, 2);
      expect(totals.lineCount, 2);
      expect(totals.units, 6);
      expect(totals.taxableBase, 400);
      expect(totals.vatAmount, 84);
      expect(totals.totalWithVat, 484);
    },
  );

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
