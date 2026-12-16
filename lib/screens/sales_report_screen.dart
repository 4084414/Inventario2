import 'package:material_ui/material_ui.dart';

import '../models/sale.dart';
import '../repositories/sales_repository.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key, required this.repository});

  final SalesRepository repository;

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  late Future<List<Sale>> _salesFuture;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  void _loadSales() {
    _salesFuture = widget.repository.getSales();
  }

  void _retry() {
    setState(_loadSales);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Informe de ventas')),
      body: FutureBuilder<List<Sale>>(
        future: _salesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'No se pudieron cargar las ventas: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Volver a intentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final sales = snapshot.data;
          if (sales == null) {
            return const Center(
              child: Text('El repositorio no devolvió ventas.'),
            );
          }
          if (sales.isEmpty) {
            return const Center(child: Text('No hay ventas disponibles.'));
          }

          return ListView.separated(
            itemCount: sales.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final sale = sales[index];
              final date =
                  '${sale.date.year.toString().padLeft(4, '0')}-'
                  '${sale.date.month.toString().padLeft(2, '0')}-'
                  '${sale.date.day.toString().padLeft(2, '0')}';
              return ListTile(
                title: Text(sale.category),
                subtitle: Text(
                  '$date · Base: ${sale.netAmount.toStringAsFixed(2)} €'
                  ' · IVA: ${sale.vatAmount.toStringAsFixed(2)} €',
                ),
                trailing: Text('${sale.totalWithVat.toStringAsFixed(2)} €'),
              );
            },
          );
        },
      ),
    );
  }
}
