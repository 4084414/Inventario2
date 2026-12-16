class Sale {
  const Sale({
    required this.id,
    required this.date,
    required this.category,
    required this.customer,
    required this.product,
    required this.units,
    required this.unitPrice,
    required this.amount,
    required this.vatAmount,
  });

  factory Sale.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Cada venta debe ser un objeto JSON.');
    }

    final id = json['id'];
    final dateValue = json['date'];
    final category = json['category'];
    final customer = json['customer'];
    final product = json['product'];
    final units = json['units'];
    final unitPrice = json['unitPrice'];
    final amount = json['amount'];
    final vatAmount = json['vatAmount'];
    final date = dateValue is String ? DateTime.tryParse(dateValue) : null;

    if (id is! String ||
        id.trim().isEmpty ||
        date == null ||
        category is! String ||
        category.trim().isEmpty ||
        customer is! String ||
        customer.trim().isEmpty ||
        product is! String ||
        product.trim().isEmpty ||
        units is! int ||
        units < 1 ||
        unitPrice is! num ||
        amount is! num ||
        vatAmount is! num ||
        !unitPrice.toDouble().isFinite ||
        !amount.toDouble().isFinite ||
        !vatAmount.toDouble().isFinite ||
        unitPrice < 0 ||
        amount < 0 ||
        vatAmount < 0) {
      throw const FormatException(
        'Una venta tiene datos vacíos o valores no válidos.',
      );
    }

    return Sale(
      id: id,
      date: date,
      category: category,
      customer: customer,
      product: product,
      units: units,
      unitPrice: unitPrice.toDouble(),
      amount: amount.toDouble(),
      vatAmount: vatAmount.toDouble(),
    );
  }

  final String id;
  final DateTime date;
  final String category;
  final String customer;
  final String product;
  final int units;
  final double unitPrice;
  final double amount;
  final double vatAmount;

  double get netAmount => amount;
  double get totalWithVat => amount + vatAmount;
}
