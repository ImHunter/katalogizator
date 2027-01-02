# Historial de cambios

## [Unreleased]

## [1.8.0+14] - 2027-01-02

### Añadido

- Todas las pantallas excepto la principal tienen ahora un botón de «Casa» en
  la barra superior para volver rápidamente a la pantalla principal.

### Cambiado

- En la pantalla «Vecinos», el nombre del ancla cuyos vecinos se muestran
  aparece ahora debajo del título.

### Corregido

- En el modo de escaneo normal, la confirmación del escaneo ahora vibra con un
  solo pulso de 200 ms, como «Fallo»: el breve toque de 30 ms podía no sentirse.
- En el modo de definición de vecinos, cada escaneo se confirma ahora con un solo
  pulso de 200 ms, como «Fallo»: antes los pulsos breves podían no activarse.

## [1.7.3+13] - 2027-01-02

### Corregido

- La importación de una copia rechaza un archivo demasiado grande o sospechoso
  antes de descomprimirlo, protegiendo la memoria y el almacenamiento.

## [1.7.2+12] - 2027-01-02

### Cambiado

- La vibración de búsqueda ya no depende del ajuste del sistema «Vibración al
  tocar»: el retorno se controla con el interruptor de la aplicación «Respuesta
  al escaneo».

## [1.7.1+11] - 2027-01-02

### Cambiado

- En el modo de búsqueda, un escaneo repetido de la misma etiqueta se suprime
  ahora durante 0,8 segundos en lugar de 1 segundo.
- La vibración de búsqueda ahora es más clara: «Frío» y «Fallo» — un pulso de
  200 ms, «Tibio» y «Caliente» — dos pulsos de 200 ms con una pausa de 300 ms,
  «Bingo» — un pulso de 800 ms.
- Salir de la tarjeta durante la búsqueda ahora apaga el modo y cierra la
  pantalla de inmediato, sin preguntar; el historial ya está guardado.
- Durante la búsqueda «Bingo» y la detección de vecinos, la pantalla ya no se
  apaga. El historial de búsqueda y el registro de vecinos tienen altura limitada,
  se desplazan y conservan las últimas 20 entradas.

## [1.7.0+10] - 2027-01-01

### Añadido

- En el modo de búsqueda, un indicador de calor (tres barras de nivel de señal)
  aparece sobre la pantalla durante 1,5 segundos.

### Cambiado

- El aspecto del catálogo ahora coincide con el resto de la aplicación: las
  anclas parecen encabezados de sección, se ha quitado el fondo de color y los
  pictogramas de los objetos ya no tienen marco.
- El intervalo de supresión de repeticiones de la misma etiqueta se reduce a
  1 segundo.
- La vibración de la búsqueda ahora distingue los niveles: «Frío» y «Fallo» —
  un pulso corto, «Tibio» y «Caliente» — dos cortos, «Bingo» — uno largo; un
  escaneo repetido ya no interrumpe la señal principal.
- La barra superior de la tarjeta de entidad vuelve a mostrar el tipo («Objeto»,
  «Caja», «Ancla»); el icono del tipo permanece al principio del nombre editable
  y el nombre no se duplica.
- En la pantalla «Vecinos», un vecino se añade ahora con el botón flotante «+»
  en la esquina inferior derecha; el botón independiente «Añadir vecino» ya no
  está.
- Salir de la pantalla «Vecinos» durante la definición de vecinos ahora apaga el
  modo y cierra la pantalla de inmediato, sin preguntar; los cambios ya están
  guardados.

## [1.6.0+9] - 2027-01-01

### Añadido

- En modo normal, escanear una etiqueta conocida de caja o ancla abre la pantalla
  «Contenido»: una lista plana de objetos con filtros de etiquetas, contadores de
  cajas y objetos y el botón «Abrir ficha». Escanear otra etiqueta conocida sustituye
  el contenido en la misma pantalla. La descripción del objeto, si se ha introducido,
  aparece debajo de su nombre.

### Cambiado

- En la tarjeta del ancla se ha eliminado el botón «Vecinos» independiente: la fila
  de vecinos ahora es pulsable (con una flecha) y abre la pantalla de vecinos.
- En el selector de vecino ahora se ve para qué ancla se elige: el título «Elegir
  vecino» y la línea fija «Vecino para el ancla «X»» debajo.
- La tarjeta de entidad ya no tiene título en la barra superior: el icono del tipo
  está ahora al principio del nombre editable, que se muestra una sola vez.

## [1.5.0+8] - 2026-12-29

### Cambiado

- En las tarjetas de objeto y caja, un campo «Caja»/«Ancla» relleno abre, al
  tocarlo o mantenerlo pulsado, la tarjeta de la entidad vinculada; un campo
  vacío abre el selector al tocarlo.
- En los selectores de caja y ancla el valor actual se muestra en negrita; «+»
  crea la entidad y abre su tarjeta de inmediato, y al volver se regresa a la
  tarjeta original con el campo relleno.

## [1.4.0+7] - 2026-12-28

### Añadido

- Añadidos idiomas de la interfaz: ucraniano, kazajo, bielorruso, alemán, francés y
  español.
- El selector de idioma en Ajustes ahora es una lista desplegable; el nombre de la
  aplicación en el lanzador está localizado y las últimas notas de la versión están
  traducidas a todos los idiomas de la interfaz.
- Exportación con un solo toque a `Documents/antresol` en Android 10+; el cambio de
  carpeta y «Guardar como…» están disponibles en el menú «Exportar datos».
- Tarjeta de la última exportación en Ajustes: ubicación, tamaño, contenido,
  advertencias y enlaces a los resultados completos y al registro de exportaciones.
- Desde los detalles de una entrada del registro se puede importar ese archivo de
  inmediato.
- Importación desde la última exportación, otro archivo o copias recientes; confirmación
  con una tabla «ahora / en el archivo» y una copia de seguridad opcional (desactivada de
  forma predeterminada).
- Ajustes ahora incluye un vaciado completo del catálogo: se eliminan las entidades, las
  etiquetas y las fotos de la base de datos; los archivos de fotos en disco se conservan.

### Cambiado

- Los archivos nuevos se llaman `antresol-…`; la importación solo acepta archivos con el
  marcador `.asl`. Las copias antiguas sin él no se importan.
- El registro guarda el tamaño, el URI, las etiquetas, las etiquetas NFC, la duración y
  las versiones; los registros del formato anterior se leen sin pérdida.
- Los objetos tienen nuevos pictogramas: el catálogo muestra si un objeto tiene fotos y
  descripción, y la ficha del objeto usa su propio pictograma de contorno en lugar del
  icono anterior.
- El pie de foto ahora se muestra bajo la foto principal y se edita ahí mismo, sin
  diálogo ni menú de pulsación larga.
- El botón de eliminar de la ficha indica ahora qué se elimina: «Eliminar objeto»,
  «Eliminar caja» o «Eliminar ancla».
- El menú de una etiqueta NFC desconocida ahora explica que aún no está vinculada y
  permite elegir el tipo —caja o ancla— para crear un objeto nuevo o vincular la
  etiqueta a uno existente.

## [1.3.0+6] - 2026-12-27

### Añadido

- Ajustes → Acerca de ahora tiene un elemento «Novedades» con el historial de versiones.

### Cambiado

- Se quitó el elemento «Acerca de» del menú principal; la sección ahora solo está en
  Ajustes.
