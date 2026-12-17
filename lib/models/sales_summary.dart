import 'sale.dart';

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

class SalesSummaryTotals {
  const SalesSummaryTotals({
    required this.categoryCount,
    required this.lineCount,
    required this.units,
    required this.taxableBase,
    required this.vatAmount,
  });

  factory SalesSummaryTotals.fromSales(List<Sale> sales) {
    return SalesSummaryTotals(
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

class SalesSummary {
  factory SalesSummary(Iterable<Sale> sales) {
    final salesList = List<Sale>.of(sales);
    return SalesSummary._(
      sales: List<Sale>.unmodifiable(salesList),
      groups: _groupSalesByCategory(salesList),
      totals: SalesSummaryTotals.fromSales(salesList),
    );
  }

  const SalesSummary._({
    required this.sales,
    required this.groups,
    required this.totals,
  });

  final List<Sale> sales;
  final List<SalesCategoryGroup> groups;
  final SalesSummaryTotals totals;

  static List<Sale> filterByPeriod(
    Iterable<Sale> sales, {
    DateTime? start,
    DateTime? end,
  }) {
    final startDate = start == null ? null : _dateOnlyUtc(start);
    final endDate = end == null ? null : _dateOnlyUtc(end);
    if (startDate != null && endDate != null && endDate.isBefore(startDate)) {
      throw ArgumentError('The period end must not be before its start.');
    }

    return List<Sale>.unmodifiable(
      sales.where((sale) {
        final saleDate = _dateOnlyUtc(sale.date);
        return (startDate == null || !saleDate.isBefore(startDate)) &&
            (endDate == null || !saleDate.isAfter(endDate));
      }),
    );
  }

  static DateTime _dateOnlyUtc(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}

List<SalesCategoryGroup> _groupSalesByCategory(Iterable<Sale> sales) {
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
  return List<SalesCategoryGroup>.unmodifiable(groups);
}
