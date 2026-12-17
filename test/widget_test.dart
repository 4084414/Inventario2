import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import 'package:almacenactividad1/main.dart';

const _productosDePrueba = [
  Producto(
    codigo: 'CAM-001',
    nombre: 'Camiseta',
    categoria: 'Ropa',
    stock: 24,
    precioUnitario: 5.9,
    stockMinimo: 8,
  ),
  Producto(
    codigo: 'ABR-001',
    nombre: 'Abrigo',
    categoria: 'Ropa',
    stock: 6,
    precioUnitario: 49.95,
    stockMinimo: 10,
  ),
  Producto(
    codigo: 'PAN-001',
    nombre: 'Pantalón',
    categoria: 'Ropa',
    stock: 14,
    precioUnitario: 24.5,
    stockMinimo: 6,
  ),
  Producto(
    codigo: 'GUA-001',
    nombre: 'Guantes',
    categoria: 'Ropa',
    stock: 2,
    precioUnitario: 8.75,
    stockMinimo: 5,
  ),
  Producto(
    codigo: 'CLA-001',
    nombre: 'Clavos',
    categoria: 'Ferretería',
    stock: 15,
    precioUnitario: 7.5,
    stockMinimo: 5,
  ),
  Producto(
    codigo: 'MAR-001',
    nombre: 'Martillo',
    categoria: 'Ferretería',
    stock: 4,
    precioUnitario: 12.9,
    stockMinimo: 3,
  ),
  Producto(
    codigo: 'TOR-001',
    nombre: 'Tornillos',
    categoria: 'Ferretería',
    stock: 20,
    precioUnitario: 3.25,
    stockMinimo: 10,
  ),
  Producto(
    codigo: 'TAL-001',
    nombre: 'Taladro',
    categoria: 'Ferretería',
    stock: 8,
    precioUnitario: 59.9,
    stockMinimo: 4,
  ),
  Producto(
    codigo: 'DET-001',
    nombre: 'Detergente',
    categoria: 'Limpieza',
    stock: 7,
    precioUnitario: 4.2,
    stockMinimo: 8,
  ),
  Producto(
    codigo: 'ESC-001',
    nombre: 'Escoba',
    categoria: 'Limpieza',
    stock: 12,
    precioUnitario: 6.8,
    stockMinimo: 4,
  ),
  Producto(
    codigo: 'BAY-001',
    nombre: 'Bayetas',
    categoria: 'Limpieza',
    stock: 3,
    precioUnitario: 2.5,
    stockMinimo: 6,
  ),
  Producto(
    codigo: 'LEJ-001',
    nombre: 'Lejía',
    categoria: 'Limpieza',
    stock: 20,
    precioUnitario: 1.85,
    stockMinimo: 7,
  ),
];

Future<void> _abrirInventario(WidgetTester tester) async {
  await tester.pumpWidget(
    const AplicacionInventario(catalogoInicial: _productosDePrueba),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el menú de informes abre el informe de inventario', (
    tester,
  ) async {
    await _abrirInventario(tester);

    await tester.tap(find.byTooltip('Informes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Informe de inventario'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.byType(PdfPreview), findsOneWidget);
    expect(find.text('Imprimir PDF'), findsOneWidget);
    expect(find.text('Compartir PDF'), findsOneWidget);
    expect(find.text('Guardar PDF'), findsOneWidget);
  });

  testWidgets('el menú de informes abre el informe de ventas', (tester) async {
    await initializeDateFormatting('es_ES');
    await _abrirInventario(tester);

    await tester.tap(find.byTooltip('Informes'));
    await tester.pumpAndSettle();

    expect(find.text('Informe de inventario'), findsOneWidget);
    expect(find.text('Informe de ventas'), findsOneWidget);

    await tester.tap(find.text('Informe de ventas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.text('Informe de ventas'), findsOneWidget);
    expect(find.byType(PdfPreview), findsOneWidget);
    expect(find.text('Imprimir PDF'), findsOneWidget);
    expect(find.text('Compartir PDF'), findsOneWidget);
    expect(find.text('Guardar PDF'), findsOneWidget);
  });

  testWidgets('añade y elimina productos sin confirmación', (tester) async {
    await tester.pumpWidget(const AplicacionInventario());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mi inventario'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('3'), findsNothing);

    await tester.tap(find.text('Añadir producto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('Código')), 'TEST-001');
    await tester.enterText(
      find.byKey(const ValueKey('Nombre')),
      'Producto de prueba',
    );
    await tester.enterText(find.byKey(const ValueKey('Categoría')), 'Pruebas');
    await tester.enterText(find.byKey(const ValueKey('Stock')), '12');
    await tester.enterText(find.byKey(const ValueKey('Stock mínimo')), '3');
    await tester.enterText(
      find.byKey(const ValueKey('Precio unitario (€)')),
      '2,50',
    );
    await tester.tap(find.text('Añadir').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Producto de prueba'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Producto de prueba'), findsOneWidget);

    final botonBorrar = find.descendant(
      of: find.ancestor(
        of: find.text('Producto de prueba'),
        matching: find.byType(Card),
      ),
      matching: find.byTooltip('Eliminar producto'),
    );
    await tester.ensureVisible(botonBorrar);
    await tester.tap(botonBorrar);
    await tester.pumpAndSettle();

    expect(find.text('Producto de prueba'), findsNothing);
    expect(find.text('Eliminar producto'), findsNothing);

    await tester.tap(find.byTooltip('Ver informe PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Productos en el informe: 12'), findsOneWidget);
  });

  testWidgets('filtra los productos por categoría', (tester) async {
    await _abrirInventario(tester);

    await tester.tap(find.byKey(const ValueKey('filtroCategoria')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ferretería').last);
    await tester.pumpAndSettle();

    expect(find.text('Clavos'), findsOneWidget);
    expect(find.text('Camiseta'), findsNothing);
    expect(find.text('Abrigo'), findsNothing);
  });

  testWidgets('combina categoría y filtro de stock bajo', (tester) async {
    await _abrirInventario(tester);

    await tester.tap(find.byKey(const ValueKey('filtroStockBajo')));
    await tester.pumpAndSettle();
    expect(find.text('Abrigo'), findsOneWidget);
    expect(find.text('Camiseta'), findsNothing);
    expect(find.text('Clavos'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filtroCategoria')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ferretería').last);
    await tester.pumpAndSettle();

    expect(
      find.text('No hay productos que coincidan con los filtros'),
      findsOneWidget,
    );
    expect(find.text('Clavos'), findsNothing);
  });

  testWidgets(
    'el informe muestra filtros, contador accesible y previsualización',
    (tester) async {
      final semantics = tester.ensureSemantics();

      await _abrirInventario(tester);
      await tester.tap(find.byTooltip('Ver informe PDF'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const ValueKey('filtroCategoriaInforme')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Ropa'), findsOneWidget);
      expect(find.text('Ferretería'), findsOneWidget);
      expect(find.text('Limpieza'), findsOneWidget);
      await tester.tap(find.text('Todas las categorías').last);
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.descendant(
          of: find.byType(PantallaInformeInventario),
          matching: find.text('Categoría'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PantallaInformeInventario),
          matching: find.text('Solo stock bajo'),
        ),
        findsOneWidget,
      );
      expect(find.text('Imprimir PDF'), findsOneWidget);
      expect(find.text('Compartir PDF'), findsOneWidget);
      expect(find.text('Guardar PDF'), findsOneWidget);
      expect(find.text('Productos en el informe: 12'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Aparecen 12 productos en el informe'),
        findsOneWidget,
      );
      expect(find.byType(PdfPreview), findsOneWidget);

      final previewInicial = tester.widget<PdfPreview>(find.byType(PdfPreview));
      await tester.tap(find.byKey(const ValueKey('filtroStockBajoInforme')));
      await tester.pump();

      expect(find.text('Productos en el informe: 4'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Aparecen 4 productos en el informe'),
        findsOneWidget,
      );
      final previewActualizada = tester.widget<PdfPreview>(
        find.byType(PdfPreview),
      );
      expect(previewActualizada.key, isNot(previewInicial.key));
      expect(previewActualizada.pdfFileName, 'informe_inventario.pdf');
      semantics.dispose();
    },
  );

  test('genera un PDF válido con el inventario', () async {
    await initializeDateFormatting('es_ES');
    final formatoPrecio = NumberFormat.currency(
      locale: 'es_ES',
      symbol: '€',
      decimalDigits: 2,
      customPattern: '#,##0.00 ¤',
    );
    expect(formatoPrecio.format(1234.5), '1.234,50 €');

    final productos = List.generate(
      60,
      (indice) => Producto(
        codigo: 'TEST-$indice',
        nombre: 'Producto de prueba $indice',
        categoria: 'Pruebas',
        stock: indice,
        precioUnitario: 2.5,
        stockMinimo: 10,
      ),
    );

    final pdf = await generarInformeInventarioPdf(
      productos: productos,
      filtro: 'Pruebas',
    );

    expect(String.fromCharCodes(pdf.take(4)), '%PDF');
    final contenido = latin1.decode(pdf);
    final totalPaginas = RegExp(r'/Count (\d+)').firstMatch(contenido);
    expect(totalPaginas, isNotNull);
    expect(int.parse(totalPaginas!.group(1)!), greaterThan(1));

    final pdfSinCoincidencias = await generarInformeInventarioPdf(
      productos: const [],
      filtro: 'Ferretería · Solo stock bajo',
    );
    expect(String.fromCharCodes(pdfSinCoincidencias.take(4)), '%PDF');
  });
}
