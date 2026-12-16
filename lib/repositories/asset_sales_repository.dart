import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/sale.dart';
import 'sales_repository.dart';

class AssetSalesRepository implements SalesRepository {
  AssetSalesRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const _assetPath = 'assets/data/ventas.json';

  final AssetBundle _bundle;

  @override
  Future<List<Sale>> getSales() async {
    final content = await _bundle.loadString(_assetPath);
    final data = jsonDecode(content);
    if (data is! List) {
      throw const FormatException('Las ventas deben estar en una lista JSON.');
    }

    return List<Sale>.unmodifiable(data.map(Sale.fromJson));
  }
}
