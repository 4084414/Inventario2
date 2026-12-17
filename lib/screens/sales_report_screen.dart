import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../models/sale.dart';
import '../models/sales_summary.dart';
import '../reports/sales_report.dart';
import '../repositories/sales_repository.dart';

List<Sale> filterSalesByPeriod(List<Sale> sales, DateTimeRange? period) {
  return SalesSummary.filterByPeriod(
    sales,
    start: period?.start,
    end: period?.end,
  );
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

  Future<Uint8List> _createPdf() async {
    final sales = filterSalesByPeriod(await _salesFuture, _period);
    return SalesReport(sales: sales, periodLabel: _periodLabel).generatePdf();
  }

  Future<void> _printPdf() async {
    try {
      await Printing.layoutPdf(
        name: 'informe_ventas.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) => _createPdf(),
      );
    } on Exception catch (error) {
      _showError(error);
    }
  }

  Future<void> _sharePdf() async {
    try {
      await Printing.sharePdf(
        bytes: await _createPdf(),
        filename: 'informe_ventas.pdf',
      );
    } on Exception catch (error) {
      _showError(error);
    }
  }

  Future<void> _savePdf() async {
    try {
      final path = await FileSaver.instance.saveAs(
        name: 'informe_ventas',
        bytes: await _createPdf(),
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        dialogTitle: 'Guardar informe de ventas',
      );
      if (!mounted) return;
      final message = path == null
          ? 'No se guardó el informe.'
          : 'El informe se guardó como informe_ventas.pdf.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Exception catch (error) {
      _showError(error);
    }
  }

  void _showError(Exception error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No se pudo preparar el informe: $error')),
    );
  }

  String get _previewKey {
    final period = _period;
    if (period == null) return 'todas-las-fechas';
    return '${period.start.year}-${period.start.month}-${period.start.day}-'
        '${period.end.year}-${period.end.month}-${period.end.day}';
  }

  Widget _buildReportContent() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            children: [
              Text(_periodLabel),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _printPdf,
                    icon: const Icon(Icons.print_outlined),
                    label: const Text('Imprimir PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _sharePdf,
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Compartir PDF'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('guardarPdfVentas'),
                    onPressed: _savePdf,
                    icon: const Icon(Icons.save_alt_outlined),
                    label: const Text('Guardar PDF'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: PdfPreview(
            key: ValueKey(_previewKey),
            build: (_) => _createPdf(),
            pdfFileName: 'informe_ventas.pdf',
            initialPageFormat: PdfPageFormat.a4,
            canChangePageFormat: false,
            canChangeOrientation: false,
            allowPrinting: false,
            allowSharing: false,
            useActions: false,
            canDebug: false,
            shouldRepaint: true,
            loadingWidget: const Center(child: CircularProgressIndicator()),
            onError: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('No se pudo mostrar el PDF: $error'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No se pudieron cargar las ventas: $error',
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
        ],
      ),
      body: FutureBuilder<List<Sale>>(
        future: _salesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return _buildLoadingError(snapshot.error!);

          final allSales = snapshot.data;
          if (allSales == null) {
            return const Center(
              child: Text('El repositorio no devolvió ventas.'),
            );
          }
          return _buildReportContent();
        },
      ),
    );
  }
}
