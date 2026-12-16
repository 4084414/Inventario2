class Sale {
  const Sale({
    required this.id,
    required this.date,
    required this.category,
    required this.netAmount,
    required this.vatAmount,
  });

  factory Sale.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Cada venta debe ser un objeto JSON.');
    }

    final id = json['id'];
    final dateValue = json['date'];
    final category = json['category'];
    final netAmount = json['netAmount'];
    final vatAmount = json['vatAmount'];
    final date = dateValue is String ? DateTime.tryParse(dateValue) : null;

    if (id is! String ||
        id.trim().isEmpty ||
        date == null ||
        category is! String ||
        category.trim().isEmpty ||
        netAmount is! num ||
        vatAmount is! num ||
        !netAmount.toDouble().isFinite ||
        !vatAmount.toDouble().isFinite ||
        netAmount < 0 ||
        vatAmount < 0) {
      throw const FormatException(
        'Una venta tiene datos vacíos o valores no válidos.',
      );
    }

    return Sale(
      id: id,
      date: date,
      category: category,
      netAmount: netAmount.toDouble(),
      vatAmount: vatAmount.toDouble(),
    );
  }

  final String id;
  final DateTime date;
  final String category;
  final double netAmount;
  final double vatAmount;

  double get totalWithVat => netAmount + vatAmount;
}
