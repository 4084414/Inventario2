# Inventario con informe PDF

Aplicación Flutter para consultar productos del almacén y preparar un informe
PDF en español. Al iniciar, carga el catálogo desde
[`assets/data/productos.json`](assets/data/productos.json), que incluye 12
productos de las categorías Ropa, Ferretería y Limpieza.

En la pantalla del informe se puede filtrar por categoría y por stock bajo.
Desde ahí también se puede previsualizar, imprimir, compartir o guardar el
archivo `informe_inventario.pdf`.

El informe de ventas carga sus datos mediante un repositorio desacoplado, con
`assets/data/ventas.json` como fuente de ejemplo. Permite seleccionar o quitar
un periodo de fechas y generar un PDF con gráfico de importe por categoría,
detalle de líneas y subtotales con IVA.

El botón «Informes» abre el menú común para acceder al informe de inventario o
al de ventas. Ambos disponen de vista previa, impresión, compartir y guardar
el PDF.

La memoria explica cómo se construyó y qué cálculos incluye el informe:
[`docs/memoria_informe.md`](docs/memoria_informe.md).

Para comprobar la aplicación, ejecuta `flutter test` y `flutter analyze`.
