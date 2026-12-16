# Memoria del informe de inventario

## De dónde salen los productos

El catálogo inicial está en `assets/data/productos.json`. Tiene 12 productos
repartidos entre Ropa, Ferretería y Limpieza. La aplicación lee ese archivo al
arrancar y comprueba que cada registro tenga código, nombre, categoría, stock,
precio y stock mínimo válidos. Si el catálogo no se puede leer, la pantalla
explica el problema y permite volver a intentarlo.

El generador del PDF no lleva productos escritos a mano: recibe la lista actual
del inventario. Así, los filtros se aplican a los datos que la persona está
viendo, incluidos los productos que añada durante esa sesión.

## Filtros y contenido

Se puede elegir una categoría concreta o «Todas las categorías», y activar
«Solo stock bajo». Los filtros se combinan y el PDF indica cuáles se aplicaron.
Cuando no queda ningún producto, aparece un mensaje en vez de una tabla vacía.

El informe usa `ReportTemplate` y `pw.MultiPage` para repartir el contenido
entre páginas. La plantilla común fija las fuentes Roboto, los márgenes A4, la
cabecera con título, subtítulo y fecha de generación, y el pie con la
numeración. `InformeInventario` aporta el título, el filtro como subtítulo y
`buildContent()` con el detalle y el resumen. La tabla repite sus títulos al
continuar en otra página.

## Cambios hechos a la tabla

La tabla parte de `pw.TableHelper.fromTextArray`, como en la versión básica del
paquete PDF. Después se adaptó para el inventario: las filas bajo el stock
mínimo se distinguen con rojo claro, las columnas de stock y de importes se
alinean a la derecha y los precios se presentan como moneda española.

Cada producto muestra el valor de su stock (unidades por precio unitario). El
resumen calcula el número de productos, las unidades totales, cuántos productos
están bajo el mínimo y el valor total almacenado.

## Vista previa y acciones

La pantalla integra `PdfPreview` debajo de los filtros. Al cambiar una opción,
se vuelve a generar el informe con la lista resultante. Los botones permiten
imprimir, compartir y guardar el PDF con el nombre `informe_inventario.pdf`.
Guardar abre el selector de destino del dispositivo; compartir ofrece las
opciones disponibles en ese dispositivo.

Los filtros tienen etiquetas visibles y los botones tienen texto y un tamaño de
toque mínimo de 48 píxeles. Además, un anuncio accesible comunica cuántos
productos aparecen en el informe y se actualiza al cambiar los filtros.
