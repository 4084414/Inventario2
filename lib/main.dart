import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'repositories/asset_sales_repository.dart';
import 'repositories/sales_repository.dart';
import 'screens/sales_report_screen.dart';

// Cargamos la información de fechas en español antes de arrancar la aplicación.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES');
  runApp(const AplicacionInventario());
}

// Aquí se define el idioma, el aspecto general y la pantalla inicial.
class AplicacionInventario extends StatelessWidget {
  const AplicacionInventario({
    super.key,
    this.catalogoInicial,
    this.salesRepository,
  });

  final List<Producto>? catalogoInicial;
  final SalesRepository? salesRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inventario',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      // Estos delegados traducen los componentes estándar de Material y Flutter.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B58),
          surface: const Color(0xFFF7F8F6),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8F6),
        useMaterial3: true,
      ),
      home: PantallaInventario(
        catalogoInicial: catalogoInicial,
        salesRepository: salesRepository,
      ),
    );
  }
}

// Datos que guardamos y mostramos para cada producto del inventario.
class Producto {
  const Producto({
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.stock,
    required this.precioUnitario,
    required this.stockMinimo,
  });

  factory Producto.fromJson(Object? dato) {
    if (dato is! Map<String, dynamic>) {
      throw const FormatException('Cada producto debe ser un objeto JSON.');
    }

    final codigo = dato['codigo'];
    final nombre = dato['nombre'];
    final categoria = dato['categoria'];
    final stock = dato['stock'];
    final precioUnitario = dato['precioUnitario'];
    final stockMinimo = dato['stockMinimo'];
    if (codigo is! String ||
        codigo.trim().isEmpty ||
        nombre is! String ||
        nombre.trim().isEmpty ||
        categoria is! String ||
        categoria.trim().isEmpty ||
        stock is! int ||
        stockMinimo is! int ||
        precioUnitario is! num ||
        stock < 0 ||
        stockMinimo < 0 ||
        !precioUnitario.toDouble().isFinite ||
        precioUnitario < 0) {
      throw const FormatException(
        'Un producto tiene datos vacíos o valores no válidos.',
      );
    }

    return Producto(
      codigo: codigo,
      nombre: nombre,
      categoria: categoria,
      stock: stock,
      precioUnitario: precioUnitario.toDouble(),
      stockMinimo: stockMinimo,
    );
  }

  // Código que permite distinguir este producto de los demás.
  final String codigo;
  // Nombre que aparece como título de su tarjeta.
  final String nombre;
  // Categoría a la que pertenece.
  final String categoria;
  // Unidades que hay disponibles ahora.
  final int stock;
  // Precio de una unidad del producto.
  final double precioUnitario;
  // Cantidad mínima que se quiere mantener en el almacén.
  final int stockMinimo;
}

// Leemos y validamos el archivo que trae los productos de ejemplo del almacén.
Future<List<Producto>> cargarCatalogoInventario() async {
  final contenido = await rootBundle.loadString('assets/data/productos.json');
  final datos = jsonDecode(contenido);
  if (datos is! List) {
    throw const FormatException('El catálogo debe ser una lista de productos.');
  }
  return datos.map(Producto.fromJson).toList();
}

// Pantalla que muestra los productos y permite añadirlos o eliminarlos.
class PantallaInventario extends StatefulWidget {
  const PantallaInventario({
    super.key,
    this.catalogoInicial,
    this.salesRepository,
  });

  final List<Producto>? catalogoInicial;
  final SalesRepository? salesRepository;

  @override
  State<PantallaInventario> createState() => _PantallaInventarioState();
}

class _PantallaInventarioState extends State<PantallaInventario> {
  final List<Producto> _productos = [];
  bool _cargando = true;
  String? _errorCarga;

  // La opción vacía representa «Todas las categorías».
  String _categoriaSeleccionada = '';
  bool _soloStockBajo = false;

  @override
  void initState() {
    super.initState();
    final catalogo = widget.catalogoInicial;
    if (catalogo == null) {
      _cargarProductos();
    } else {
      _productos.addAll(catalogo);
      _cargando = false;
    }
  }

  // Leemos el catálogo inicial del JSON y avisamos claramente si no se puede abrir.
  Future<void> _cargarProductos() async {
    try {
      final productos = await cargarCatalogoInventario();
      if (!mounted) return;
      setState(() {
        _productos
          ..clear()
          ..addAll(productos);
        _cargando = false;
        _errorCarga = null;
      });
    } on Exception catch (error) {
      _mostrarErrorCarga(error);
    } on FlutterError catch (error) {
      _mostrarErrorCarga(error);
    }
  }

  void _mostrarErrorCarga(Object error) {
    if (!mounted) return;
    setState(() {
      _cargando = false;
      _errorCarga = 'No se pudo cargar el inventario: $error';
    });
  }

  void _reintentarCarga() {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    _cargarProductos();
  }

  // Recoge las categorías que existen y las ordena para el desplegable.
  List<String> get _categorias {
    final categorias =
        _productos.map((producto) => producto.categoria).toSet().toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return categorias;
  }

  // Devuelve todos los productos o solo los de la categoría seleccionada.
  List<Producto> get _productosFiltrados {
    return _productos
        .where(
          (producto) =>
              (_categoriaSeleccionada.isEmpty ||
                  producto.categoria == _categoriaSeleccionada) &&
              (!_soloStockBajo || producto.stock < producto.stockMinimo),
        )
        .toList();
  }

  // Abre el formulario y añade el producto cuando se pulsa «Añadir».
  Future<void> _abrirFormulario() async {
    final productoGuardado = await showDialog<Producto>(
      context: context,
      builder: (context) => FormularioProducto(
        // El formulario compara estos códigos para evitar que se repitan.
        codigosExistentes: _productos
            .map((producto) => producto.codigo.toLowerCase())
            .toSet(),
      ),
    );

    // Si se cancela o la pantalla se cierra, no añadimos nada.
    if (!mounted || productoGuardado == null) return;
    setState(() => _productos.add(productoGuardado));
  }

  // Borra el producto seleccionado inmediatamente y actualiza la pantalla.
  void _eliminarProducto(Producto producto) {
    setState(() {
      _productos.remove(producto);
      if (_categoriaSeleccionada == producto.categoria &&
          !_productos.any(
            (existente) => existente.categoria == _categoriaSeleccionada,
          )) {
        _categoriaSeleccionada = '';
      }
    });
  }

  // Abre el informe y conserva los filtros elegidos en la pantalla principal.
  Future<void> _abrirInforme() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PantallaInformeInventario(
          productos: List<Producto>.of(_productos),
          categoriaInicial: _categoriaSeleccionada,
          soloStockBajoInicial: _soloStockBajo,
        ),
      ),
    );
  }

  Future<void> _abrirInformeVentas() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SalesReportScreen(
          repository: widget.salesRepository ?? AssetSalesRepository(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categorias = _categorias;
    final productosVisibles = _productosFiltrados;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi inventario'),
        actions: [
          IconButton(
            tooltip: 'Informe de ventas',
            onPressed: _abrirInformeVentas,
            icon: const Icon(Icons.bar_chart),
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: Text('Cargando el inventario...'))
          : _errorCarga != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorCarga!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reintentarCarga,
                      child: const Text('Volver a intentar'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Categoría',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              key: const ValueKey('filtroCategoria'),
                              value: _categoriaSeleccionada,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('Todas las categorías'),
                                ),
                                ...categorias.map(
                                  (categoria) => DropdownMenuItem(
                                    value: categoria,
                                    child: Text(categoria),
                                  ),
                                ),
                              ],
                              onChanged: (categoria) {
                                if (categoria == null) return;
                                setState(
                                  () => _categoriaSeleccionada = categoria,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ver informe PDF',
                        onPressed: _abrirInforme,
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                      ),
                    ],
                  ),
                ),
                CheckboxListTile(
                  key: const ValueKey('filtroStockBajo'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Solo stock bajo'),
                  value: _soloStockBajo,
                  onChanged: (activado) {
                    setState(() => _soloStockBajo = activado ?? false);
                  },
                ),
                Expanded(
                  child: productosVisibles.isEmpty
                      ? Center(
                          child: Text(
                            _productos.isEmpty ? 'Aún no hay productos' : 'No hay productos que coincidan con los filtros',
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(20),
                          itemCount: productosVisibles.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, indice) {
                            final producto = productosVisibles[indice];
                            return _TarjetaProducto(
                              producto: producto,
                              alEliminar: () => _eliminarProducto(producto),
                            );
                          },
                        ),
                ),
              ],
            ),
      // El botón abre el formulario para registrar un producto nuevo.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Añadir producto'),
      ),
    );
  }
}

// Muestra los filtros y una vista previa que se actualiza con sus cambios.
class PantallaInformeInventario extends StatefulWidget {
  const PantallaInformeInventario({
    super.key,
    required this.productos,
    this.categoriaInicial = '',
    this.soloStockBajoInicial = false,
  });

  final List<Producto> productos;
  final String categoriaInicial;
  final bool soloStockBajoInicial;

  @override
  State<PantallaInformeInventario> createState() =>
      _PantallaInformeInventarioState();
}

class _PantallaInformeInventarioState extends State<PantallaInformeInventario> {
  late String _categoriaSeleccionada;
  late bool _soloStockBajo;

  @override
  void initState() {
    super.initState();
    _categoriaSeleccionada = widget.categoriaInicial;
    _soloStockBajo = widget.soloStockBajoInicial;
  }

  List<String> get _categorias =>
      widget.productos.map((producto) => producto.categoria).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  List<Producto> get _productosFiltrados => widget.productos
      .where(
        (producto) =>
            (_categoriaSeleccionada.isEmpty ||
                producto.categoria == _categoriaSeleccionada) &&
            (!_soloStockBajo || producto.stock < producto.stockMinimo),
      )
      .toList();

  String get _filtroAplicado => [
    _categoriaSeleccionada.isEmpty
        ? 'Todas las categorías'
        : _categoriaSeleccionada,
    if (_soloStockBajo) 'Solo stock bajo',
  ].join(' · ');

  Future<Uint8List> _crearPdf() {
    return generarInformeInventarioPdf(
      productos: _productosFiltrados,
      filtro: _filtroAplicado,
    );
  }

  // Imprime el mismo PDF que aparece en la vista previa.
  Future<void> _imprimir() async {
    try {
      await Printing.layoutPdf(
        name: 'informe_inventario.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) => _crearPdf(),
      );
    } on Exception catch (error) {
      _mostrarError(error);
    }
  }

  // Compartimos el informe con su nombre reconocible.
  Future<void> _compartirPdf() async {
    try {
      await Printing.sharePdf(
        bytes: await _crearPdf(),
        filename: 'informe_inventario.pdf',
      );
    } on Exception catch (error) {
      _mostrarError(error);
    }
  }

  // Abrimos el diálogo del dispositivo para que la persona elija dónde guardarlo.
  Future<void> _guardarPdf() async {
    try {
      final ruta = await FileSaver.instance.saveAs(
        name: 'informe_inventario',
        bytes: await _crearPdf(),
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        dialogTitle: 'Guardar informe PDF',
      );
      if (!mounted) return;
      final mensaje = ruta == null
          ? 'No se guardó el informe.'
          : 'El informe se guardó como informe_inventario.pdf.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    } on Exception catch (error) {
      _mostrarError(error);
    }
  }

  void _mostrarError(Exception error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No se pudo preparar el informe: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productos = _productosFiltrados;
    final cantidad = productos.length;
    final anuncio = cantidad == 1
        ? 'Aparece 1 producto en el informe'
        : 'Aparecen $cantidad productos en el informe';

    return Scaffold(
      appBar: AppBar(title: const Text('Informe de inventario')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const ValueKey('filtroCategoriaInforme'),
                      value: _categoriaSeleccionada,
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Todas las categorías'),
                        ),
                        ..._categorias.map(
                          (categoria) => DropdownMenuItem(
                            value: categoria,
                            child: Text(categoria),
                          ),
                        ),
                      ],
                      onChanged: (categoria) {
                        if (categoria == null) return;
                        setState(() => _categoriaSeleccionada = categoria);
                      },
                    ),
                  ),
                ),
                CheckboxListTile(
                  key: const ValueKey('filtroStockBajoInforme'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Solo stock bajo'),
                  value: _soloStockBajo,
                  onChanged: (activado) {
                    setState(() => _soloStockBajo = activado ?? false);
                  },
                ),
                Semantics(
                  liveRegion: true,
                  label: anuncio,
                  child: ExcludeSemantics(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Productos en el informe: $cantidad'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _imprimir,
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Imprimir PDF'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _compartirPdf,
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Compartir PDF'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('guardarPdf'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _guardarPdf,
                      icon: const Icon(Icons.save_alt_outlined),
                      label: const Text('Guardar PDF'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('El archivo se llama informe_inventario.pdf.'),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              key: ValueKey('$_categoriaSeleccionada-$_soloStockBajo'),
              build: (_) => _crearPdf(),
              pdfFileName: 'informe_inventario.pdf',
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
      ),
    );
  }
}

// Crea el informe con la lista ya filtrada y devuelve el PDF listo para imprimir.
Future<Uint8List> generarInformeInventarioPdf({
  required List<Producto> productos,
  required String filtro,
}) async {
  // Usamos las fuentes del proyecto para que los acentos y el símbolo € se vean bien.
  final fuente = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
  );
  final negrita = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
  );
  final fecha = DateFormat(
    "d 'de' MMMM 'de' y, HH:mm",
    'es_ES',
  ).format(DateTime.now());
  final formatoPrecio = NumberFormat.currency(
    locale: 'es_ES',
    symbol: '€',
    decimalDigits: 2,
    customPattern: '#,##0.00 ¤',
  );
  // El resumen y la tabla se calculan solo con los productos que recibió el filtro.
  final bajoMinimo = productos
      .where((producto) => producto.stock < producto.stockMinimo)
      .length;
  final unidadesTotales = productos.fold<int>(
    0,
    (total, producto) => total + producto.stock,
  );
  final valorTotal = productos.fold<double>(
    0,
    (total, producto) => total + producto.stock * producto.precioUnitario,
  );
  // Cada fila incluye el stock actual y el mínimo para que se puedan comparar.
  final filas = productos
      .map(
        (producto) => [
          producto.codigo,
          producto.nombre,
          producto.categoria,
          '${producto.stock} / ${producto.stockMinimo}',
          formatoPrecio.format(producto.precioUnitario),
          formatoPrecio.format(producto.stock * producto.precioUnitario),
        ],
      )
      .toList();

  final documento = pw.Document();
  documento.addPage(
    // MultiPage reparte la tabla entre páginas y repite cabecera y pie en cada una.
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      maxPages: 1000,
      theme: pw.ThemeData.withFont(base: fuente, bold: negrita),
      header: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Informe de inventario',
                style: pw.TextStyle(font: negrita, fontSize: 16),
              ),
              pw.Text('Generado: $fecha', style: pw.TextStyle(font: fuente)),
            ],
          ),
          pw.Divider(color: PdfColors.grey400),
        ],
      ),
      // El contexto conoce el número de página y el total al dibujar el pie.
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Página ${context.pageNumber} de ${context.pagesCount}'),
      ),
      build: (_) => [
        pw.Text('Filtro aplicado: $filtro'),
        if (productos.isEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 12),
            child: pw.Text(
              'No hay productos que coincidan con los filtros seleccionados.',
            ),
          )
        else ...[
          pw.TableHelper.fromTextArray(
            headers: const [
              'Código',
              'Producto',
              'Categoría',
              'Stock / mín.',
              'Precio unitario',
              'Valor del stock',
            ],
            data: filas,
            // La cabecera se repite cuando la tabla continúa en otra página.
            headerCount: 1,
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey800,
            ),
            headerStyle: pw.TextStyle(font: negrita, color: PdfColors.white),
            cellStyle: pw.TextStyle(font: fuente, fontSize: 8),
            // Alineamos juntas las columnas de stock y de importes.
            cellAlignments: const {
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
            },
            columnWidths: const {
              0: pw.FixedColumnWidth(55),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(1.4),
            },
            cellDecoration: (columna, valor, numeroFila) {
              final producto = productos[numeroFila - 1];
              return producto.stock < producto.stockMinimo
                  ? const pw.BoxDecoration(color: PdfColors.red100)
                  : const pw.BoxDecoration();
            },
          ),
          pw.Text('En rojo: productos por debajo del stock mínimo.'),
        ],
        pw.SizedBox(height: 12),
        // Al final mostramos cuántos productos hay, cuántos están bajo mínimo y su valor.
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            border: pw.Border.all(color: PdfColors.grey400),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Resumen',
                style: pw.TextStyle(font: negrita, fontSize: 12),
              ),
              pw.Text('Número de productos: ${productos.length}'),
              pw.Text('Unidades totales: $unidadesTotales'),
              pw.Text('Productos con stock bajo: $bajoMinimo'),
              pw.Text(
                'Valor total del inventario: '
                '${formatoPrecio.format(valorTotal)}',
              ),
            ],
          ),
        ),
      ],
    ),
  );

  return documento.save();
}

// Tarjeta con los datos del producto y el botón para borrarlo.
class _TarjetaProducto extends StatelessWidget {
  const _TarjetaProducto({required this.producto, required this.alEliminar});

  final Producto producto;
  final VoidCallback alEliminar;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        title: Text(producto.nombre),
        subtitle: Text(
          '${producto.codigo} · ${producto.categoria}\n'
          'Stock: ${producto.stock} uds. · '
          'Mínimo: ${producto.stockMinimo} uds. · '
          'Precio: ${producto.precioUnitario.toStringAsFixed(2)} €',
        ),
        isThreeLine: true,
        trailing: IconButton(
          tooltip: 'Eliminar producto',
          onPressed: alEliminar,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

class FormularioProducto extends StatefulWidget {
  const FormularioProducto({super.key, required this.codigosExistentes});

  // Códigos actuales del inventario, usados para detectar duplicados.
  final Set<String> codigosExistentes;

  @override
  State<FormularioProducto> createState() => _FormularioProductoState();
}

class _FormularioProductoState extends State<FormularioProducto> {
  // La clave permite validar todos los campos antes de guardar el producto.
  final _claveFormulario = GlobalKey<FormState>();
  // Cada controlador recoge lo que se escribe en su campo correspondiente.
  late final TextEditingController _controladorCodigo;
  late final TextEditingController _controladorNombre;
  late final TextEditingController _controladorCategoria;
  late final TextEditingController _controladorStock;
  late final TextEditingController _controladorPrecio;
  late final TextEditingController _controladorStockMinimo;

  @override
  void initState() {
    super.initState();
    // Al crear el formulario, todos los campos empiezan vacíos.
    _controladorCodigo = TextEditingController();
    _controladorNombre = TextEditingController();
    _controladorCategoria = TextEditingController();
    _controladorStock = TextEditingController();
    _controladorPrecio = TextEditingController();
    _controladorStockMinimo = TextEditingController();
  }

  @override
  void dispose() {
    // Cerramos los controladores al salir para liberar sus recursos.
    _controladorCodigo.dispose();
    _controladorNombre.dispose();
    _controladorCategoria.dispose();
    _controladorStock.dispose();
    _controladorPrecio.dispose();
    _controladorStockMinimo.dispose();
    super.dispose();
  }

  // Valida los campos, crea el producto y lo devuelve a la pantalla anterior.
  void _guardarProducto() {
    if (!_claveFormulario.currentState!.validate()) return;

    // Aceptamos coma o punto para que sea fácil escribir los decimales.
    final precio = double.parse(
      _controladorPrecio.text.trim().replaceAll(',', '.'),
    );
    Navigator.pop(
      context,
      Producto(
        codigo: _controladorCodigo.text.trim(),
        nombre: _controladorNombre.text.trim(),
        categoria: _controladorCategoria.text.trim(),
        stock: int.parse(_controladorStock.text.trim()),
        precioUnitario: precio,
        stockMinimo: int.parse(_controladorStockMinimo.text.trim()),
      ),
    );
  }

  // Los campos de texto no pueden quedarse vacíos.
  String? _validarTexto(String? valor, String campo) {
    if (valor == null || valor.trim().isEmpty) return 'Escribe $campo.';
    return null;
  }

  // El código debe tener contenido y ser distinto a los ya registrados.
  String? _validarCodigo(String? valor) {
    final error = _validarTexto(valor, 'un código');
    if (error != null) return error;
    if (widget.codigosExistentes.contains(valor!.trim().toLowerCase())) {
      return 'Ya existe un producto con ese código.';
    }
    return null;
  }

  // El stock y el mínimo deben ser enteros iguales o mayores que cero.
  String? _validarEntero(String? valor, String campo) {
    final numero = int.tryParse(valor?.trim() ?? '');
    if (numero == null || numero < 0) return 'Indica $campo (0 o más).';
    return null;
  }

  // El precio debe ser un número válido y no puede ser negativo.
  String? _validarPrecio(String? valor) {
    final numero = double.tryParse((valor ?? '').trim().replaceAll(',', '.'));
    if (numero == null || !numero.isFinite || numero < 0) {
      return 'Indica un precio válido (0 o más).';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Añadir producto'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _claveFormulario,
            // Cada campo tiene su etiqueta, icono y regla de validación.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _campo(
                  controlador: _controladorCodigo,
                  etiqueta: 'Código',
                  icono: Icons.qr_code_2,
                  validador: _validarCodigo,
                ),
                _campo(
                  controlador: _controladorNombre,
                  etiqueta: 'Nombre',
                  icono: Icons.label_outline,
                  validador: (valor) => _validarTexto(valor, 'un nombre'),
                ),
                _campo(
                  controlador: _controladorCategoria,
                  etiqueta: 'Categoría',
                  icono: Icons.category_outlined,
                  validador: (valor) => _validarTexto(valor, 'una categoría'),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _campo(
                        controlador: _controladorStock,
                        etiqueta: 'Stock',
                        icono: Icons.inventory_outlined,
                        tipoTeclado: TextInputType.number,
                        validador: (valor) => _validarEntero(valor, 'el stock'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _campo(
                        controlador: _controladorStockMinimo,
                        etiqueta: 'Stock mínimo',
                        icono: Icons.warning_amber_outlined,
                        tipoTeclado: TextInputType.number,
                        validador: (valor) =>
                            _validarEntero(valor, 'el stock mínimo'),
                      ),
                    ),
                  ],
                ),
                _campo(
                  controlador: _controladorPrecio,
                  etiqueta: 'Precio unitario (€)',
                  icono: Icons.euro_outlined,
                  tipoTeclado: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validador: _validarPrecio,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        // Cancelar cierra el formulario sin añadir ningún producto.
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardarProducto, child: const Text('Añadir')),
      ],
    );
  }

  // Crea campos con el mismo diseño y comportamiento.
  Widget _campo({
    required TextEditingController controlador,
    required String etiqueta,
    required IconData icono,
    required String? Function(String?) validador,
    TextInputType? tipoTeclado,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey(etiqueta),
        controller: controlador,
        keyboardType: tipoTeclado,
        validator: validador,
        decoration: InputDecoration(
          labelText: etiqueta,
          prefixIcon: Icon(icono),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
