import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../models/sale.dart';
import '../reports/sales_report.dart';
import '../repositories/sales_repository.dart';

List<Sale> filterSalesByPeriod(List<Sale> sales, DateTimeRange? period) {
  if (period == null) return List<Sale>.of(sales);

  final start = DateTime(
    period.start.year,
    period.start.month,
    period.start.day,
  );
  final endExclusive = DateTime(
    period.end.year,
    period.end.month,
    period.end.day + 1,
  );

  return sales
      .where(
        (sale) =>
            !sale.date.isBefore(start) && sale.date.isBefore(endExclusive),
      )
      .toList();
}

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key, required this.repository});

  final SalesRepository repository;

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  late Future<List<Sale>> _salesFuture;
  DateTimeRange? _period;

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

  Future<void> _selectPeriod() async {
    final period = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _period,
      locale: const Locale('es', 'ES'),
      helpText: 'Selecciona un periodo',
      cancelText: 'Cancelar',
      confirmText: 'Aplicar',
    );
    if (!mounted || period == null) return;
    setState(() => _period = period);
  }

  void _clearPeriod() {
    setState(() => _period = null);
  }

  String get _periodLabel {
    final period = _period;
    if (period == null) return 'Periodo: todas las fechas';

    final dateFormat = DateFormat('d MMM y', 'es_ES');
    return 'Periodo: ${dateFormat.format(period.start)} – '
        '${dateFormat.format(period.end)}';
  }

  Future<void> _printPdf() async {
    try {
      final sales = filterSalesByPeriod(await _salesFuture, _period);
      final report = SalesReport(sales: sales, periodLabel: _periodLabel);
      await Printing.layoutPdf(
        name: 'informe_ventas.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) => report.generatePdf(),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo preparar el informe: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Informe de ventas'),
        actions: [
          IconButton(
            tooltip: 'Seleccionar periodo',
            onPressed: _selectPeriod,
            icon: const Icon(Icons.date_range),
          ),
          if (_period != null)
            IconButton(
              tooltip: 'Quitar filtro de periodo',
              onPressed: _clearPeriod,
              icon: const Icon(Icons.filter_alt_off),
            ),
          IconButton(
            tooltip: 'Imprimir informe PDF',
            onPressed: _printPdf,
            icon: const Icon(Icons.print_outlined),
          ),
        ],
      ),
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

          final allSales = snapshot.data;
          if (allSales == null) {
            return const Center(
              child: Text('El repositorio no devolvió ventas.'),
            );
          }
          final sales = filterSalesByPeriod(allSales, _period);
          if (sales.isEmpty) {
            return Center(
              child: Text(
                _period == null
                    ? 'No hay ventas disponibles.'
                    : 'No hay ventas en el periodo seleccionado.',
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_periodLabel),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: sales.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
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
                      trailing: Text(
                        '${sale.totalWithVat.toStringAsFixed(2)} €',
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
