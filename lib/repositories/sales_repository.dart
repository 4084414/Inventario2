import '../models/sale.dart';

abstract class SalesRepository {
  Future<List<Sale>> getSales();
}
