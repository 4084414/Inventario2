import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:almacenactividad1/models/sale.dart';
import 'package:almacenactividad1/repositories/asset_sales_repository.dart';
import 'package:almacenactividad1/repositories/sales_repository.dart';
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
}
