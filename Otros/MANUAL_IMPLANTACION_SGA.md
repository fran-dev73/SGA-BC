# Manual de implantación de SGA

Para quien configura SGA: vosotros o el partner. Se hace una vez y se toca solo para ampliar o corregir. El día a día de quien trabaja está en el [manual de usuario](MANUAL_USUARIO_SGA.md). Cómo funciona por dentro, en la [documentación técnica](DOCUMENTACION_TECNICA_SGA.md).

## Índice

1. [Roles y permisos](#1-roles-y-permisos)
2. [Configuración SGA](#2-configuración-sga)
3. [Zonas](#3-zonas)
4. [Crear las ubicaciones](#4-crear-las-ubicaciones)
5. [Tipo y capacidad](#5-tipo-y-capacidad)
6. [Etiquetas de ubicación](#6-etiquetas-de-ubicación)
7. [Carga inicial](#7-carga-inicial)
8. [Empezar de cero](#8-empezar-de-cero) (y llevar la configuración a otra base)
9. [Tareas programadas](#9-tareas-programadas)
10. [Consulta desde fuera (API y MCP)](#10-consulta-desde-fuera-api-y-mcp)
11. [Lista de comprobación](#11-lista-de-comprobación)

---

## Antes de empezar: datos de Business Central

SGA se apoya en el maestro de BC. Sin estos datos, la configuración de abajo no sirve de nada. Hacerlo en este orden:

1. **Almacén.** El almacén de BC en el que se trabaja. SGA lleva sus propias ubicaciones (huecos): no usa las ubicaciones de BC ni necesita *Ubicación obligatoria*.
2. **Productos con palé.** En la ficha del producto, *Cód. palé por defecto* con una unidad de medida de palé en su *Unidades de medida* y su factor (cuántas unidades base tiene el palé). Sin ese factor mayor que 1, el producto se cuenta como si no tuviera palé: no cabe en las ubicaciones con capacidad y la carga inicial no lo ubica por huecos.
3. **Series.** Una serie de números para *Nºs orden SGA* (apartado 2); sin ella no se puede enviar ningún pedido a SGA. Los SSCC de los palés que entran sin etiqueta salen de las series de la *Configuración de inventario*, *Nº serie EAN-128 - IA00* (número de 9 dígitos) y *Nº serie ind. extensión IA00* (dígito de extensión), las mismas de las etiquetas de palé del resto del sistema; sin ellas no se puede ubicar un palé que entra sin etiqueta.
4. **Lotes de BC (opcional).** Para tener trazabilidad por lote en los albaranes y facturas de venta, el producto fabricado necesita un código de seguimiento con *Seguimiento específico de lote* (y, si se quiere caducidad, *Usar fechas de caducidad* y la *Fórmula de caducidad* en su ficha). Con eso, el *Lote* del ensamblado pasa solo al seguimiento de BC y el picking lo escribe en el pedido. BC no deja cambiar el código de seguimiento de un producto que ya tiene movimientos.
5. **Usuarios.** Cada persona con su usuario de BC y su rol (apartado 1), antes de configurar la PDA.

## 1. Roles y permisos

1. En *Mi configuración* > *Rol*, elige **Almacén SGA**. El rol de *Procesador de pedidos* tiene los mismos menús. A quien prepara con PDA se le asigna **Preparador SGA (PDA)**.
2. Menús: **Almacén SGA** (día a día), **Almacén SGA - Consultas**, **Almacén SGA - Informes** y **Almacén SGA - Configuración**. Productos, pedidos y albaranes de venta y compra están en la barra de navegación del rol center.
3. Conjuntos de permisos: **PermissionSet-SGA** para todos y **SGA - Responsable de almacén** para los responsables (añade *Inicializar contenido*, que solo existe en entornos de prueba). Quién puede asignar órdenes y cambiar su prioridad lo dice *Responsable picking SGA* en Configuración de usuarios, cuando la configuración exige asignación. Para abrir productos, pedidos y albaranes hacen falta además los permisos estándar de BC.
4. En *Configuración de usuarios*, marca **Responsable picking SGA** a quien asigne órdenes, y **Carretillero SGA** a quien haga las reposiciones.

## 2. Configuración SGA

Menú **Almacén SGA - Configuración** > **Configuración SGA**.

| Pestaña | Qué se pone |
|---|---|
| General | *Almacén por defecto* y *Zona por defecto* |
| Ubicaciones por flujo | *Ubic. ajustes*: donde van las faltas que se regularizan. Tiene que ser una ubicación SGA; mejor sin tipo. *Playa por defecto*: la playa con la que nacen las órdenes de picking de venta (apartado 3) |
| Estrategias | Estrategia de ubicación, de compras y de ensamblados; estrategia de picking (FIFO, FEFO o por orden de ubicación). Con FEFO, lo que tiene caducidad sale por la más próxima y lo demás por antigüedad, como FIFO. *Días de aviso de caducidad* (30 por defecto): desde cuándo avisa la pila *Caducados o próximos a caducar*. Ver *Estrategias de ubicación*, más abajo |
| Análisis ABC | Días de ventas y cortes de las clases A y B |
| Controles | Ver tabla siguiente |
| Numeración | *Nºs orden SGA*: obligatoria para crear órdenes de picking y reposiciones. Los SSCC no se configuran aquí: ver *Series* en *Antes de empezar* |

| Control | Qué hace |
|---|---|
| Control capacidad | Avisar o Bloquear cuando una ubicación se pasa de su capacidad |
| Permitir desvío ubicación | Admite recoger de un hueco distinto del propuesto, y dejar en uno distinto del propuesto al ubicar (Ubicar producto, Ubicar recepciones y ensamblados, Imprimir y ubicar) |
| Exigir confirmar ubicación | En *Ubicar producto*, obliga a escanear la etiqueta del hueco en el que se deja cada línea (columna *Ubicación leída*) |
| Exigir asignación de picking | Las órdenes nacen pendientes de asignar y las asigna un responsable |
| Permitir cantidad negativa | Solo para arranques |

### Estrategias de ubicación

Primero se busca en las ubicaciones de almacenamiento y, si ninguna sirve, en las de picking; las ubicaciones sin tipo no se proponen nunca. Con zonas reservadas (apartado 3), solo se busca en las que tocan al producto. Dentro de cada tipo, la estrategia decide el orden. En todas, los huecos se recorren por **secuencia de picking**, de menor a mayor, que es la ruta física del almacén.

| Estrategia | Orden de búsqueda |
|---|---|
| **Estándar** | 1. Ubicación fija del producto. 2. Consolidar: un hueco que ya tenga ese producto. 3. Primer hueco con sitio en la ruta |
| **Priorizar consolidación** | 1. Consolidar. 2. Primer hueco con sitio en la ruta |
| **Solo ubicación fija** | Solo la ubicación fija del producto. Si no tiene, o no cabe, *No se puede ubicar* |
| **Primera libre por ruta** | Primer hueco con sitio en la ruta |
| **Solo hueco vacío** | Primer hueco totalmente vacío en la ruta |

- **Ubicación fija del producto**: un hueco con *Producto fijo* igual al producto. El *Nº de estante* de la ficha del producto no se usa.
- **Consolidar**: entre los huecos que ya tienen el producto y admiten la entrada, el de menor secuencia de picking.

Qué estrategia usa cada pantalla:

| Pantalla o proceso | Estrategia | Por defecto |
|---|---|---|
| Ubicar recepciones | *Estrategia ubic. compras* | Estándar |
| Ubicar ensamblados | *Estrategia ubic. ensamblados* | Solo hueco vacío |
| Imprimir y ubicar palés (producción) | *Estrategia ubic. ensamblados* | Solo hueco vacío |
| Ubicar producto | *Estrategia ubicación* | Estándar |
| Trasladar contenido a otra zona | *Estrategia ubicación*, dentro de la zona elegida | Estándar |
| Reposiciones de picking | Estándar, solo huecos de picking | Fija |
| Carga inicial, *Huecos libres* | Palés: primer hueco vacío sin producto fijo. Resto: Priorizar consolidación | Fija |
| Carga inicial, ubicación fija o indicada | Sin estrategia: la ubicación fija del producto o la indicada | Fija |
| Ubicar seleccionadas | Igual que la carga inicial, pero primero almacenamiento y luego picking. Entra como entrada manual, con SSCC nuevo | Fija |

## 3. Zonas

**Zonas SGA** agrupa ubicaciones (por ejemplo RESERVA o CÁMARA). La zona no tiene tipo: en una misma zona puede haber ubicaciones de almacenamiento y de picking. El tipo se pone en cada ubicación.

**Playas.** Cada playa donde se dejan los pedidos preparados es una zona con la casilla **Playa** marcada, sin ubicaciones (por ejemplo PLAYA1, PLAYA2). Después, en *Configuración SGA*, elige la *Playa por defecto*.

**Zonas reservadas a unos productos.** Para dedicar un pasillo (o parte) a un tipo de producto, crea una zona y rellena:

- **Reservada a clase de artículo**: la *Clase de artículo* de la ficha del producto (por ejemplo *Prod. externo*).
- **Reservada a descripción con**: **solo para productos externos.** Un texto que tiene que estar en la descripción del producto, sin distinguir mayúsculas: `(NAC)` con precinto, `(SP)` sin precinto. Admite varios textos separados por `|`, y el producto entra si su descripción contiene cualquiera de ellos: `(SP)|(EXP)` reserva la zona a los externos con `(SP)` o con `(EXP)`. Solo se puede poner si *Reservada a clase de artículo* es *Prod. externo*; si no, da error.

> **`(NAC)` y `(SP)` solo cuentan en los productos externos.** A los productos propios (y a las demás clases) no se les mira nunca la descripción: aunque lleven `(NAC)` o `(SP)`, no van a esas zonas.

El producto tiene que cumplir las dos condiciones que tenga la zona. Después da la zona a los huecos del pasillo con *Generar ubicaciones* o *Cambiar en bloque* (con los huecos vacíos). Los huecos de la zona pueden ser de almacenamiento, de picking o de los dos tipos.

Ejemplo: zona **EXT-NAC** = *Prod. externo* + `(NAC)` (con precinto) y zona **EXT-SP** = *Prod. externo* + `(SP)|(EXP)` (sin precinto o de exportación).

Con eso:

- un producto que cumple una zona reservada solo se propone en ella (y en las demás que cumpla). Si se llena, no se propone nada y el mensaje dice que no queda sitio en sus zonas, para que el responsable decida (ampliar la zona, liberar huecos…);
- los demás productos nunca se proponen en una zona reservada, aunque tenga huecos vacíos;
- si alguien deja a mano un producto fuera de sus zonas, o uno de otros en una zona reservada, SGA avisa y pide confirmación; no lo impide.

Las zonas reservadas se leen al empezar cada pantalla o proceso: un cambio en ellas se nota al volver a abrirla. Un pasillo puede tener huecos de varias zonas; para ver cuáles son de cada una, en el *Mapa 3D* elige la zona en **Zona** y se resaltan sus huecos.

## 4. Crear las ubicaciones

Se crean, cambian y eliminan solo desde el menú *Almacén SGA - Configuración*. Desde *Consultas*, *Ubicaciones SGA* y su ficha se abren en modo ver.

- **Ubicaciones del almacén** (en Configuración) abre *Ubicaciones SGA* con **Nuevo** y **Eliminar**, y la ficha editable. **Nuevo** crea una ubicación suelta a mano (por ejemplo un fondo de pasillo). El código tiene que ser `xxx-xx-xx` con los mismos límites que *Generar ubicaciones*: pasillo de 001 a 999, estantería de 01 a 99 y altura de 00 a 99; la descripción nace con el código y se cambia en la ficha, y la secuencia sale del código. **Eliminar** en la lista borra las seleccionadas, una o muchas (filtre y seleccione todas con Ctrl+A): pide confirmación, borra las vacías, deja las que tienen contenido y dice cuántas ha borrado y cuántas se quedan. En la ficha, **Eliminar** borra esa ubicación si está vacía.

- **Generar ubicaciones** crea los huecos de golpe. Pide almacén, zona, pasillo desde y hasta (1 a 999), estantería desde y hasta (1 a 99), altura desde y hasta (dos cifras, de 00 a 99), tipo de ubicación y capacidad en palés. Pasillo, estantería y altura van de uno en uno: el pasillo 108 con estanterías de 01 a 21 y alturas de 00 a 03 crea 84 ubicaciones, de 108-01-00 a 108-21-03.
- El código sale como `pasillo-estantería-altura` con ceros: `101-15-03`. De él salen la secuencia de picking (el orden de recorrido: cuanto menor, antes) y los mapas.
- Lánzalo una vez por zona y por grupo de pasillos iguales. Se puede relanzar para ampliar: lo que ya existe no se toca.
- Al terminar dice cuántas ha creado, cuántas ya existían y cuántas posiciones de un fondo de pasillo se han saltado.
- **Recalcular ubicaciones** vuelve a calcular el estado y la ocupación de todas y, si se marca, reconstruye el contenido desde los movimientos.

## 5. Tipo y capacidad

1. En **Ubicaciones SGA** filtra por código (por ejemplo, el pasillo 103). La vista *Sin tipo* enseña las que faltan.
2. Selecciónalas y pulsa **Cambiar en bloque**. Marca solo lo que quieras cambiar: capacidad, control de capacidad, mezcla de productos, tipo y zona.
3. Una sola ubicación se cambia en su ficha, que además tiene producto fijo, mezcla de lotes y secuencia de picking.

La configuración de una ubicación solo se cambia si está vacía. Bloquearla se puede siempre.

**Fondo de pasillo.** Una ubicación a ras de suelo al fondo del pasillo con sitio para varios palés de productos distintos. Se crea con **Nuevo** en *Ubicaciones del almacén*, con un código de la posición siguiente a la última estantería y altura 01 (`101-31-01`), para que el mapa la dibuje en su sitio, y una descripción con la que nombrarla ("Fondo pasillo 101"). En su ficha: tipo *Almacenamiento*, *Capacidad* = palés que caben, las dos mezclas y **Fondo de pasillo** marcados. Al marcarla, su posición no puede tener otras alturas, y mientras esté marcada no se pueden crear (ni a mano ni con *Generar ubicaciones*, que las salta). En el mapa 3D, coloreado por estado, sale en rosa (con la parte oscura hasta donde está ocupada) y su ficha flotante dice *Fondo de pasillo*.

**Capacidad en palés.** Cada producto se cuenta con su *Cód. palé por defecto*: medio palé ocupa 0,5. Un producto sin palé en su ficha no cabe en una ubicación con capacidad. Con 0 no hay capacidad declarada: no limita, nunca sale como llena y su ocupación queda a 0 %.

## 6. Etiquetas de ubicación

En **Ubicaciones SGA**, selecciona los huecos y pulsa **Imprimir etiquetas**. Cada etiqueta lleva el código de la ubicación y su código de barras. Hay que pegarlas antes de empezar a trabajar, por pasillos: el preparador escanea la etiqueta del hueco del que recoge (siempre) y, con *Exigir confirmar ubicación*, la del hueco en el que deja la mercancía en *Ubicar producto*.

## 7. Carga inicial

En **producción** el stock se da de alta a mano: *Ubicar producto* o *Alta de stock* desde la PDA. El proceso automático **Carga inicial de contenido** ubica en los huecos el stock que ya tiene BC y es **solo para entornos de prueba**: en producción no sale en *Configuración SGA* y, si se lanza, da error (también en simulación). Lo que sigue de este proceso vale solo para el sandbox; el cierre de la carga, para los dos.

En *Configuración SGA*, el grupo **Puesta en marcha** tiene los pasos en el orden en que se hacen: *Generar ubicaciones* → *Inicializar contenido* (solo sandbox, para repetir desde cero) → *Carga inicial de contenido* (solo sandbox) → *Preparar prueba de entrada manual* (solo sandbox) → *Simular paso a lotes* → *Cerrar carga inicial* → *Preparar SGA*. Si se salta el orden, da error y no hace nada:

- *Carga inicial de contenido* (sin simular) y *Preparar prueba de entrada manual* solo con la carga inicial **sin cerrar**.
- En un entorno de pruebas, para repetir la puesta en marcha se empieza siempre por *Inicializar contenido* del almacén entero: deja SGA como antes de la carga y, si estaba cerrada, la vuelve a abrir. En producción no hay vuelta atrás: una vez cerrada, la carga no se repite.
- *Preparar prueba de entrada manual*, *Simular paso a lotes* y *Cerrar carga inicial* piden que haya algo ubicado en SGA (de la carga inicial o de la entrada manual).

1. Antes:
   - los productos tienen *Cód. palé por defecto* y *Unidad medida venta*, y las ubicaciones tienen tipo y capacidad;
   - la carga ubica **todo el stock de BC que no está en ninguna ubicación**: un albarán de compra o un ensamblado registrado ya es stock de BC y lo coge la carga. Mientras la carga no se cierra, *Ubicar recepciones* y *Ubicar ensamblados* no enseñan nada; sirven para lo que llega después del cierre.
2. *Ubicación de destino* = **Huecos libres**: cada palé completo a un hueco vacío y el resto junto en otro hueco con sitio. Se llena primero picking y luego almacenamiento. Para que picking no se llene de palés de unos pocos productos, *Máx. ubicaciones de picking por producto* (por defecto 1) limita cuántas ocupa cada uno. Sus ubicaciones reservadas (producto fijo) se llenan igualmente. Los **fondos de pasillo** son lo último: solo se usan cuando no queda sitio en ninguna otra ubicación, y entonces se llenan con varios palés hasta su capacidad. La **materia prima** (*Clase de artículo* = *Mat. prima*) no se parte en palés: cada lote entero va a un solo sitio, primero junto al mismo producto, si no al primer hueco vacío y si no al primer hueco con sitio, en almacenamiento y luego en picking. No necesita palé en su ficha.
3. Lánzala primero con **Solo simular**: hace la carga completa, enseña lo que no se podría cargar y la deshace.
4. Al terminar dice cuántas unidades se han ubicado y cuántas se han quedado sin sitio. Si alguna se ha quedado fuera, sale **Resultado de la carga inicial** solo con esas líneas y el motivo de cada una; lo ubicado no se lista. El motivo dice, por separado para almacenamiento y para picking, cuántas ubicaciones hay y por qué no sirven (llenas, bloqueadas, el producto ya tiene su máximo de picking, no vacías…), y acaba con **Para ubicarlo:** y lo que se puede hacer: liberar o crear ubicaciones de ese tipo, subir *Máx. ubicaciones de picking por producto*, desbloquear… Cuando haya sitio, lo que se quedó fuera se ubica repitiendo la carga o a mano con **Ubicar producto**, que cuenta lo mismo que la carga.
5. Mientras la carga no se cierra, se puede relanzar sin riesgo: carga, lote a lote, solo lo que falta (stock de BC menos lo ya ubicado), lo mismo que cuenta **Ubicar producto**.

Con el almacén lleno, que no se puede vaciar para que la carga lo ubique, el stock se da de alta donde ya está, palé a palé desde la PDA, con **Alta de stock SGA** (manual de usuario, apartado 4). No limita la cantidad a lo pendiente de ubicar: lo que no cuadre con BC sale en la **Conciliación**.

**Cerrar la carga inicial.** La carga se puede hacer con este proceso, a mano (*Ubicar producto*, *Alta de stock* desde la PDA) o mezclando los dos. Cuando se da por terminada, en *Configuración SGA* se pulsa **Cerrar carga inicial**. Pide confirmación y guarda en **Último mov. carga inicial** el último movimiento de producto de BC en ese momento. Es el arranque de SGA: pone en marcha también las tareas programadas (apartado 9). Si falta el almacén por defecto o la numeración *Nºs orden SGA*, no cierra y dice qué falta.

- Las recepciones, los ensamblados y las tareas de producción registrados hasta ese movimiento ya formaban parte del stock que se intentó ubicar. No vuelven a salir en *Ubicar recepciones*, *Ubicar ensamblados* ni *Imprimir y ubicar*.
- Lo que no se pudo ubicar queda solo en **Pendiente de ubicar**.
- Lo que se registre después sale en su pantalla como siempre.
- Mientras no se cierra, no sale ninguna entrada registrada: todo se ubica desde *Pendiente de ubicar*. Un palé de *Imprimir y ubicar* cuyo ensamblado aún no está registrado se ubica siempre, porque todavía no es stock de BC.
- Se puede volver a cerrar más tarde, y el corte avanza.

Los productos bloqueados no se cargan: deben tener existencias a cero. Si se desbloquean con stock, salen en *Pendiente de ubicar* como cualquier otro.

## 8. Empezar de cero

**Inicializar contenido** (solo responsables y **solo en entornos de prueba**: en producción no sale en *Configuración SGA* y, si se lanza, da error) deja el almacén sin nada ubicado: borra el contenido, los movimientos de ubicación y las órdenes de picking sin terminar. Las ubicaciones y el stock de BC no cambian. Con **Eliminar también las ubicaciones** borra además los huecos del almacén entero. No se puede deshacer. Sin filtro de productos, si la carga inicial estaba cerrada la vuelve a abrir (lo avisa al pedir confirmación): hasta cerrarla otra vez, las entradas solo se ubican desde *Pendiente de ubicar*. Con filtro de productos, el cierre se queda y lo de esos productos vuelve a *Pendiente de ubicar*.

**Llevar la configuración a otra base** (de un sandbox de pruebas a la definitiva). Se hace con un paquete de configuración estándar de BC:

1. **En el origen**, en *Configuración SGA* pulsa **Crear paquete de configuración SGA**. Crea o rehace el paquete *SGA* y lo abre. Lleva, en este orden:
   - las **zonas**;
   - las **ubicaciones**, solo su configuración: zona, tipo, secuencia, capacidad, bloqueo, mezclas, fondo y producto fijo;
   - la **configuración SGA**.

   No lleva el estado ni las reservas de las ubicaciones, ni el *Último mov. carga inicial*, ni ningún contenido o movimiento. Los valores se copian tal cual, sin validar.
2. En el paquete, **Exportar paquete**. Se descarga un fichero `.rapidstart`.
3. **En la base definitiva**, ve a *Paquetes de configuración* > **Importar paquete** con ese fichero. Después, en el paquete, **Aplicar paquete** y revisa que no haya errores.
4. Pulsa **Recalcular ubicaciones**, haz la carga inicial (apartado 7) y **Cerrar carga inicial**.

Antes de importar, en la base definitiva tienen que existir con los mismos códigos los almacenes, la serie de *Nos. orden SGA* y los productos que figuren como *Producto fijo*. Los datos de las fichas de producto (*Cód. palé por defecto*, *Clase de artículo*…) no van en este paquete. Los campos SGA de *Configuración de usuarios* (*Responsable picking SGA*, *Carretillero SGA*) tampoco: se marcan en destino.

### Simular el paso a lotes

Para pasar productos sin lotes de BC a seguimiento por lote, lo que manda es lo contado en SGA: primero se hace la entrada manual (*Alta de stock* en la PDA o *Ubicar producto*), tecleando el lote de cada palé. Después, en *Configuración SGA*, **Simular paso a lotes** enseña sin registrar nada, por producto y almacén:

- **Stock BC**, **Contado en SGA** y la **Diferencia**.
- Debajo, los **lotes que se crearían** en BC con lo contado de cada uno. Lo contado sin lote y el stock que no está en SGA tomarían el lote `INI` con la fecha.
- La **Situación**: cuadra, diferencia por decidir, no contado en SGA, ya lleva lotes (no se toca) o **no se puede pasar** y por qué (compras o devoluciones de compra abiertas, traspasos sin terminar, reservas, órdenes de picking SGA sin terminar, ensamblados abiertos, stock negativo).

Vistas: *Solo resumen*, *Con diferencia* y *No se pueden pasar*. **Actualizar** la recalcula.

**Prueba en sandbox (temporal, se retira al terminar las pruebas).** *Preparar prueba de entrada manual*, en *Configuración SGA*, solo funciona en entornos de prueba. Tras una *Carga inicial de contenido* real, deja SGA como si se hubiera hecho la entrada manual: pone el lote `MAN-<producto>` a los palés sin lote de productos sin lotes de BC y crea diferencias en una muestra fija de productos (1 de cada 10 con un palé de menos, 1 de cada 20 con uno de más, 1 de cada 20 sin contar). No toca el stock de BC ni las líneas reservadas. Solo se prepara una vez: para repetirla hay que inicializar el contenido y volver a cargar. Orden de la prueba: *Inicializar contenido* → *Carga inicial de contenido* (sin simular) → *Preparar prueba de entrada manual* → *Simular paso a lotes*.

## 9. Tareas programadas

Las tareas de SGA de la cola de proyectos se crean y se ponen en marcha solas al pulsar **Cerrar carga inicial**, en la categoría **SGA**. **Preparar SGA**, en *Configuración SGA*, hace lo mismo cuando haga falta: crea las que falten y pone en marcha las que estén paradas, sin duplicar ni cambiar la programación de las que ya existen. Los horarios se pueden cambiar después en la propia entrada de la **Cola de proyectos**.

| Tarea | Codeunit (ID) | Qué hace | Cuándo |
|---|---|---|---|
| Planificar reposiciones SGA | *Reposiciones SGA* (51113) | Rellena los huecos de picking vacíos (producto fijo o el último que tuvieron) y lleva a picking los productos que no están, los de más rotación primero | Cada hora de 7:00 a 20:00, de lunes a viernes |
| Análisis ABC SGA | *Análisis ABC SGA* (51107) | Calcula las clases de rotación | Los lunes a las 3:00 |

Las tareas se ejecutan con el usuario que las pone en marcha: tiene que tener licencia completa, el permiso de SGA y permiso para la cola de proyectos.

La segunda ronda de picking no se programa: se lanza a mano desde **Órdenes de picking SGA**.

## 10. Consulta desde fuera (API y MCP)

SGA publica tres API de solo lectura, en el grupo `ht/sga/v1.0`:

| API | Qué da |
|---|---|
| `zonasSGA` | Zonas con su reserva y su número de ubicaciones |
| `ubicacionesSGA` | Cada ubicación: zona, tipo, secuencia, capacidad, bloqueo, fondo, producto fijo, estado, ocupación y cantidad |
| `contenidoUbicacionesSGA` | Qué hay en cada ubicación: producto, lote, SSCC, cantidades y caducidad |

No dejan cambiar nada. Para consultarlas con un asistente de IA por el servidor MCP de Business Central:

1. En **Configuraciones de servidor de Model Context Protocol (MCP)** (página 8350), crea una configuración con **API Tools** activado y añade estas tres páginas.
2. Registra una aplicación en Microsoft Entra con el permiso delegado *Financials.ReadWrite.All* de Dynamics 365 Business Central y la URI de redirección del cliente. Un administrador del tenant tiene que dar el consentimiento.
3. En el cliente, la dirección es `https://mcp.businesscentral.dynamics.com`, con el tenant, el entorno, la empresa y el nombre de la configuración. Los copia **Avanzado** > **Connection String** de esa configuración.

Quien consulta ve solo lo que le dejan sus permisos de BC: necesita **PermissionSet-SGA**.

## 11. Lista de comprobación

Antes de dar el almacén por operativo:

- [ ] Datos de BC listos: almacén con ubicación obligatoria, palés con factor, serie *Nºs orden SGA* y series de SSCC de la configuración de inventario (antes de empezar).
- [ ] Rol y permisos asignados a cada usuario (apartado 1).
- [ ] Configuración SGA revisada, en especial estrategias, controles y numeración (apartado 2).
- [ ] Zonas creadas (apartado 3).
- [ ] Ubicaciones generadas con su tipo y capacidad (apartados 4 y 5).
- [ ] Carga inicial simulada, revisada y lanzada (apartado 7).
- [ ] Etiquetas impresas y pegadas por pasillos (apartado 6).
- [ ] **Cerrar carga inicial** pulsado al dar la carga por terminada, se haya hecho con el proceso o a mano (apartado 7).
- [ ] Un pedido de prueba de principio a fin, con la PDA y con el navegador.
- [ ] Tareas programadas en marcha en *Cola de proyectos*, categoría SGA (apartado 9).
