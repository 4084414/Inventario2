import 'package:flutter_test/flutter_test.dart';
import 'package:almacenactividad1/models/sale.dart';
import 'package:almacenactividad1/models/sales_summary.dart';

Sale _sale({
  required String id,
  required DateTime date,
  required String category,
  required double amount,
  required double vatAmount,
  int units = 1,
}) {
  return Sale(
    id: id,
    date: date,
    category: category,
    customer: 'Cliente $id',
    product: 'Producto $id',
    units: units,
    unitPrice: amount / units,
    amount: amount,
    vatAmount: vatAmount,
  );
}

void main() {
  test('groups categories and orders them by descending amount', () {
    final summary = SalesSummary([
      _sale(
        id: 'ropa-1',
        date: DateTime(2026, 1, 2),
        category: 'Ropa',
        amount: 80,
        vatAmount: 16.8,
      ),
      _sale(
        id: 'ferreteria',
        date: DateTime(2026, 1, 1),
        category: 'Ferretería',
        amount: 150,
        vatAmount: 31.5,
      ),
      _sale(
        id: 'ropa-2',
        date: DateTime(2026, 1, 1),
        category: 'Ropa',
        amount: 40,
        vatAmount: 8.4,
      ),
    ]);

    expect(summary.groups.map((group) => group.category), [
      'Ferretería',
      'Ropa',
    ]);
    expect(summary.groups.last.lines.map((sale) => sale.id), [
      'ropa-2',
      'ropa-1',
    ]);
    expect(summary.groups.last.amount, 120);
  });

  test('calculates taxable base, VAT, and total', () {
    final totals = SalesSummary([
      _sale(
        id: 'one',
        date: DateTime(2026, 1, 1),
        category: 'Ropa',
        amount: 100,
        vatAmount: 21,
        units: 2,
      ),
      _sale(
        id: 'two',
        date: DateTime(2026, 1, 2),
        category: 'Ferretería',
        amount: 50,
        vatAmount: 10.5,
        units: 3,
      ),
    ]).totals;

    expect(totals.taxableBase, 150);
    expect(totals.vatAmount, 31.5);
    expect(totals.totalWithVat, 181.5);
    expect(totals.categoryCount, 2);
    expect(totals.lineCount, 2);
    expect(totals.units, 5);
  });

  test('date filter includes both boundary dates and the entire end day', () {
    final sales = [
      _sale(
        id: 'before',
        date: DateTime(2026, 2, 28, 23, 59),
        category: 'Ropa',
        amount: 1,
        vatAmount: 0.21,
      ),
      _sale(
        id: 'start',
        date: DateTime(2026, 3, 1, 0, 1),
        category: 'Ropa',
        amount: 1,
        vatAmount: 0.21,
      ),
      _sale(
        id: 'end',
        date: DateTime(2026, 3, 31, 18, 30),
        category: 'Ropa',
        amount: 1,
        vatAmount: 0.21,
      ),
      _sale(
        id: 'after',
        date: DateTime(2026, 4, 1),
        category: 'Ropa',
        amount: 1,
        vatAmount: 0.21,
      ),
    ];

    final filtered = SalesSummary.filterByPeriod(
      sales,
      start: DateTime(2026, 3, 1),
      end: DateTime(2026, 3, 31),
    );

    expect(filtered.map((sale) => sale.id), ['start', 'end']);
  });
}
