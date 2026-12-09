# Manual de usuario de SGA

Para quien trabaja con SGA cada día. Cada uno lee su apartado; el último dice qué hacer cuando algo no sale. Cómo se configura está en el [manual de implantación](MANUAL_IMPLANTACION_SGA.md).

## Lo básico

- **Business Central dice cuánto hay; SGA dice dónde.** SGA no cambia el stock de BC: lo ubica en los huecos del almacén. Si no coinciden, la conciliación lo enseña (apartado 6).
- **Productos que lleva SGA:** los de inventario que no son *Producto Tianna* ni de la categoría 820. Los demás no se ubican ni se preparan: no salen en las pantallas de entradas, pendiente, conciliación ni análisis ABC, no se pueden meter en una ubicación y, en un pedido enviado a SGA, su línea se queda como esté.
- Las pantallas de SGA llevan **SGA** en el título. Se abren desde los menús del rol o desde el buscador (Alt+Q).
- Cada ubicación tiene un **tipo**:

| Tipo | Para qué es |
|---|---|
| **Almacenamiento** | La reserva. Es lo primero que se propone al ubicar, y de aquí salen las reposiciones |
| **Picking** | De donde se preparan los pedidos. Se propone al ubicar si no queda sitio en almacenamiento |
| *(en blanco)* | Muelles, ajustes… Nunca se propone |

- Una **zona** puede estar reservada a unos productos (por ejemplo, un pasillo para los productos externos con `(NAC)` en la descripción). Esos productos solo se proponen en su zona y los demás nunca se proponen en ella. Al ubicarlos, *Por qué ahí* (o *Motivo*) empieza por la zona: *Zona EXT-NAC, reservada a este producto. …*. `(NAC)` y `(SP)` solo cuentan en los **productos externos**: un producto propio no va a esas zonas aunque lo lleve en la descripción. Si lo dejas a mano en otro sitio, SGA avisa y pide confirmación.

- Todo movimiento queda en **Movimientos de ubicación**, que no se edita. Un error se corrige con otro movimiento. Solo *Inicializar contenido*, al empezar de cero en un entorno de pruebas, los borra.

| Quién | Rol de BC | Apartado |
|---|---|---|
| Oficina | Procesador de pedidos | 1 |
| Preparador | Preparador SGA (PDA) en el terminal; Almacén SGA en el ordenador | 2 |
| Carretillero | Preparador SGA (PDA) | 3 |
| Entradas | Almacén SGA | 4 |
| Responsable de almacén | Almacén SGA | 5 |
| Todos | | 6 y 7 |

---

## 1. Oficina: pedidos de venta

**Toda venta sale por picking.** No uses las acciones de almacén estándar de BC.

### Enviar un pedido

1. Lanza el pedido.
2. Pestaña **Almacén SGA** > **Enviar a SGA**.

SGA crea las órdenes de picking y **reserva** la ubicación y el lote de cada cosa: otro pedido ya no lo ve disponible. Las órdenes se dividen así:

- cada palé completo de una línea, una orden;
- lo que se vende en cajas (la unidad de venta del producto), una orden por producto con todas sus cajas;
- las unidades sueltas de todas las líneas, juntas en órdenes de hasta un palé.

Por ejemplo, 4 palés de un producto y 2 cajas de otro son 5 órdenes.

No deja enviarlo si no está lanzado, si tiene una orden sin terminar, si todo lo que queda por servir ya está recogido o si un producto no tiene *Cód. palé por defecto* en su ficha. **Un pedido enviado a SGA ya no se puede volver a abrir.**

### Si falta stock

- Las órdenes se crean con lo que hay y el aviso dice qué falta de cada producto. Solo da error si no hay nada ubicado de ningún producto del pedido.
- Cuando haya stock y estén terminadas todas las órdenes del pedido, se envía lo que falta: en el pedido, otra vez **Enviar a SGA**; para todos los pedidos a la vez, **Segunda ronda de picking** en *Órdenes de picking SGA*.
- Mientras tanto el pedido sale como *Parcial*. Si se decide servirlo así, se registra el envío de lo preparado.

### Ver cuánto está preparado

- **Estado preparación SGA**, en el pedido y en la lista: *Sin preparar*, *Parcial* o *Preparado*. En blanco si no queda nada por enviar.
- En la lista de pedidos, pestaña **Almacén SGA**: **Ver preparados**, **Ver preparados en parte** y **Ver todos**.
- En las líneas, la columna *Cantidad preparada* (si no se ve, añádela con *Personalizar*).

### Pasar al pedido

Al terminar cada orden, SGA rellena la **cantidad a enviar** y los **lotes** de cada línea. Después se registra el envío como siempre.

- Si el paso falla, repítelo con **Pasar picking al pedido** (en el pedido) o **Pasar al pedido** (en la orden). La vista *Terminadas sin pasar al pedido* de *Órdenes de picking SGA* enseña las que faltan.
- **No cambies a mano la cantidad a enviar ni los lotes**: SGA no se entera y BC y las ubicaciones se descuadran.

---

## 2. Preparador: preparar pedidos

### Empezar

- **En el terminal:** rol *Preparador SGA (PDA)* > **Preparar pedidos SGA**.
- **En el ordenador:** *Órdenes de picking SGA* > **Siguiente orden**. **Preparar** abre una orden concreta y **Asignármela** te la queda (si no se exige asignación).

Sale la orden que te toca: primero las tuyas, por prioridad. Al terminarla pasa sola a la siguiente; si no hay más, ofrece **BUSCAR SIGUIENTE ORDEN**. En el terminal, el grupo **Mi picking SGA** cuenta tus órdenes y reposiciones y las disponibles.

### Cada línea

La pantalla *Preparar picking SGA* dice:

- **VAYA A**: la ubicación. En un pedido, al lado, **→ PLAYA** y la playa donde dejar lo recogido.
- **COJA**: la cantidad, en la unidad del pedido, y la descripción del producto. En pequeño, el código, el lote, la caducidad, el palé (SSCC) y la cantidad en unidades base.
- **CONFIRME**: en rojo, pendiente; en verde, hecho.

1. Ve a la ubicación y coge el producto.
2. Si coges otra cantidad, cámbiala con **−** y **+** o tecleándola.
3. Escanea la etiqueta del hueco, o teclea su código. La línea se confirma sola y pasa a la siguiente (el botón **CONFIRMAR** hace lo mismo).

Ni el producto ni el palé se leen: solo la ubicación. Si lo leído no es una ubicación del almacén, sale en rojo con un pitido: lee la etiqueta del hueco que tienes delante. Si coges de otro hueco, escanea ese: se registra como desvío si la configuración lo permite y, si no, sale en rojo.

**Botones:**

- **Saltar**: deja la línea para el final. Si la saltas otra vez queda **retenida** para el responsable y ya no te sale.
- **Sin stock**: el producto no está en el hueco. Si aceptas buscar en otra ubicación, la pantalla dice de dónde cogerlo; si no hay en ninguna, lo dice en rojo. El hueco no se corrige solo: hay que recontarlo.

Al terminar sale *Orden terminada*, la playa en la que dejarla y que lo recogido ya está en el pedido. Si quedan líneas retenidas, dice que la orden está recorrida y cuántas quedan para el responsable. Si dice que no se ha podido pasar al pedido, avisa a oficina: no se pierde nada.

**En qué orden sale.** De un pedido salen primero los palés, luego las cajas (las de más volumen antes, para que queden abajo) y por último los sueltos. Se recoge primero de palés completos de almacenamiento, luego de picking y lo que falte de las demás ubicaciones (menos la de ajustes). Dentro de cada paso manda la estrategia de picking: lo que entró antes (FIFO), lo que antes caduca y después lo que no tiene caducidad, por lo que entró antes (FEFO), o por orden de ubicación (por su código). Lo que se traslada o se repone conserva su fecha de entrada. **Lo caducado no se coge** ni en el picking ni en las reposiciones: se queda en su ubicación, en rojo, hasta que se decida qué hacer con ello.

### Preparar el terminal (una vez)

Terminal Android con lector integrado y la app de **Business Central** de Google Play. En el programa del lector (en Zebra, *DataWedge*) crea un perfil para la app de Business Central con salida por *Intent* y la salida por teclado desactivada:

| Ajuste | Valor |
|---|---|
| Intent delivery | Broadcast intent |
| Intent action | `com.businesscentral.barcode.receive_barcode` |
| Intent category | `com.businesscentral.barcode.receive_category` |
| Clave del dato (Honeywell, Datalogic) | `com.symbol.datawedge.data_string` |
| Clave del tipo (Honeywell, Datalogic) | `com.symbol.datawedge.label_type` |

En Zebra las claves ya son esas. Un lector que escribe como un teclado (de anillo, Bluetooth) vale sin configurar nada. La pantalla no abre el teclado del terminal hasta que tocas una casilla.

---

## 3. Carretillero: reposiciones

Una **reposición** lleva mercancía de almacenamiento a un hueco de picking. Se prepara igual que un pedido (apartado 2): la línea dice **DE** origen **→ A** destino. Recoge en el origen, confirma y la mercancía pasa al destino. Si es un palé justo, la cantidad sale en palés.

- Con **Carretillero SGA** marcado, *Siguiente orden* te da lo tuyo y después las reposiciones sin asignar, nunca pedidos. Sin marcar, al revés. Lo que te asigna el responsable te llega siempre.
- Se crean solas cuando un hueco de picking se queda a cero de un producto (por una recogida, un traslado, un recuento a la baja, al quitarlo o al vaciar el hueco), salvo que ya haya una pendiente hacia ese hueco. **Planificar reposiciones** rellena además cada hueco de picking vacío con su producto fijo o, si no tiene, con el último producto que tuvo (si no está ya en otro hueco de picking), y lleva a picking los productos que no tienen nada allí, primero los que más se venden según el último análisis ABC.
- Pantalla **Huecos de picking vacíos SGA** (pila del mismo nombre, o desde *Reposiciones SGA*): cada hueco de picking vacío con su **Situación**: reposición pendiente, que se repondrá en la próxima planificación y con qué producto, o por qué no se rellena solo. **Reponer con** elige a mano el producto de un hueco y crea su reposición.
- Hace falta stock disponible en almacenamiento. Traen como mucho un palé, y el hueco espera a su producto: no se propone a otro.
- Página **Reposiciones SGA**: vistas *Por hacer* y *Hechas*; **Planificar reposiciones**, **Preparar**, **Cancelar** (libera la reserva) y **Orden**.

---

## 4. Entradas: ubicar lo que llega

| Lo que entra | Pantalla |
|---|---|
| Albarán de compra registrado | **Ubicar recepciones** |
| Palé que sale de la línea de producción | **Imprimir y ubicar palés** |
| Palé de un ensamblado que no se ubicó en la línea | **Pendiente de ubicar** |
| Cualquier otra cosa | **Ubicar producto** o **Pendiente de ubicar** |

En todas es igual: **proponer**, dejar la mercancía y **confirmar**. Si la dejas en otro hueco, cámbialo antes de confirmar; se admite si la configuración permite desvíos.

- **Palés y resto.** Cada palé completo va a su hueco y el resto (cajas o unidades) a otro.
- **SSCC.** Lee la etiqueta del palé en la columna *SSCC* (o teclea los 18 dígitos). Si el palé no trae etiqueta, déjala en blanco: al confirmar se le da un SSCC nuevo.
- **Dónde propone.** Primero almacenamiento, luego picking. Solo huecos que admiten la mercancía: no bloqueados, con sitio y sin otro producto o lote si no aceptan mezcla. Junto a cada propuesta sale el porqué.
- **Hueco reservado.** En recepciones, ensamblados e imprimir y ubicar, el hueco propuesto queda reservado para esa línea hasta que se confirma. Se suelta solo con **Otra ubicación**, al escribir otro hueco, al cambiar de tarea, al recargar o al cerrar. Si se queda colgado (por ejemplo, al cerrar el navegador): *Ubicaciones SGA* > vista *Reservadas* > **Liberar reserva**.
- En *Ubicar recepciones*, *Ubicar ensamblados* e *Imprimir y ubicar* no sale nada registrado antes de cerrar la carga inicial (ni nada mientras no se cierra): eso es de la carga, y lo que no cupo está en *Pendiente de ubicar*. Tampoco sale lo que ya se ha ubicado desde otra pantalla.
### Ubicar recepciones

1. Ajusta los filtros: fechas de registro, *Clase de artículo* (por defecto *Prod. externo*; *Todas* para no filtrar), *Producto*, *Almacén* y *Solo lo que falta por ubicar*.
2. **Proponer ubicaciones**. **Otra ubicación** si una no te convence.
3. Se ubica de palé en palé: *A ubicar* es lo que queda, sin pasar de un palé (bájalo si el palé viene incompleto). Lo que queda es lo entrado menos lo ya ubicado y menos lo que ya no está en BC (consumido, vendido o ajustado sin haberse ubicado), que sale en *Ya no está*: eso no se pide. Lee el *SSCC* y pulsa **Confirmar esta línea** o **Confirmar todo**.
4. Si a la línea le quedan palés, vuelve a **Proponer ubicaciones**.

### Ubicar ensamblados

Oculta por ahora: los palés de producción se ubican al imprimir su etiqueta (*Imprimir y ubicar palés*), y el que se quede sin ubicar sale en *Pendiente de ubicar*.

### Imprimir y ubicar palés

1. Elige la tarea que está en línea.
2. **Siguiente palé** dice la *Ubicación*, el *Por qué ahí* y si es palé completo o el último.
3. **Proponer ubicación** u **Otra ubicación**. Si lo dejas en otro hueco, escríbelo en *Ubicación*.
4. **Imprimir y ubicar**: sale la etiqueta y el palé queda ubicado con su SSCC.

En el entorno de pruebas (Sandbox), la etiqueta A5 lleva un SSCC distinto del ubicado.

Para ver dónde están los palés de un ensamblado: en la ficha o en la lista de ensamblados registrados, **Palés SGA**. Abre *Contenido de ubicaciones* con sus palés, también las cajas sueltas que se han separado. Los que ya han salido enteros no aparecen.

### Alta de stock (PDA)

Para dar de alta en SGA lo que ya está en un hueco y SGA no tiene. En la PDA, **Alta de stock SGA**. La pantalla es como la de preparar pedidos.

1. **Ubicación**, en la casilla de arriba: léela, o tócala y escribe sus 7 cifras con el teclado numérico; los guiones salen solos (`101-15-03`) y con la última cifra se comprueba sola. Si no tiene el formato o no existe en el almacén, se queda en rojo con el aviso y no hay ubicación puesta. Si está bien, se queda en verde y la marca *Ubicación* pasa a verde. Para corregirla, lee otra o toca la casilla y escribe la nueva.
2. Lee la **etiqueta del palé** en la casilla *Etiqueta del palé*, si la tiene: se queda su SSCC. Sin etiqueta, sigue sin ella.
3. **Elegir producto**: la lista sale en la misma pantalla, con los productos propios y externos que lleva SGA. Escribe una palabra o parte del código y la lista se filtra sola mientras escribes: salen todos los que la llevan en cualquier parte de la descripción o del código, sin importar mayúsculas (por ejemplo, *secas* saca todos los que tienen *secas* en la descripción). Toca el producto. La lista se desplaza con el dedo y, al llegar abajo, carga los siguientes, hasta el último. **Volver** deja el que había.
4. **Lote**: tecléalo o léelo en su casilla. Es obligatorio si el producto lleva lotes.
5. **Cantidad** con **+** y **−**, sin teclado (para una cantidad grande, toca la cifra y escríbela). El botón azul de al lado es la unidad: cada toque pasa a la siguiente (palé, caja, unidad).
6. **ACEPTAR**: queda dado de alta en el hueco. El producto, el lote y la unidad se quedan para el siguiente palé; la ubicación, la etiqueta y la cantidad se vacían, y la pantalla queda lista, desde arriba, para el siguiente sin salir.

No deja pasar de la capacidad de la ubicación: lo avisa en rojo, o pide confirmación si la ubicación (o la configuración) solo avisa. Cualquier cosa que impida el alta (capacidad, lote que falta, SSCC repetido…) sale en el aviso rojo de la propia pantalla, con pitido, y no se graba nada. No comprueba mezcla ni bloqueos (la mercancía ya está ahí) ni que la cantidad sea la pendiente de ubicar: lo que no cuadre con BC sale en la **Conciliación**. Un SSCC que ya está en el almacén da error.

### Ubicar producto

Para una cosa suelta. Indica producto, lote, unidad de medida y cantidad, o pulsa **Ubicar todo lo pendiente**. Aquí cuenta como pendiente todo el stock de BC que no está en ninguna ubicación, lo mismo que la carga inicial: también lo que la carga no pudo ubicar por falta de sitio y lo recibido o ensamblado (lo que se ubique aquí deja de salir en *Ubicar recepciones* y *Ubicar ensamblados*). Debajo se ve el cálculo: *3528 en el almacén, 2520 ya ubicado (en BOTELLA)*. La flecha de *Producto* solo enseña los productos con algo pendiente de ubicar en el almacén elegido; en almacenes grandes tarda lo mismo que calcular *Pendiente de ubicar* sin filtros. **Proponer ubicación** llena **Dónde dejarlo**: una línea por palé y una por el resto. Lee en cada línea el *SSCC* de su palé y pulsa **Confirmar todo** o **Confirmar esta línea**. Si la configuración exige confirmar ubicación, antes lee en *Ubicación leída* la etiqueta del hueco donde la dejas.

### Pendiente de ubicar

El stock de BC que no está en ninguna ubicación, lote a lote, en una sola lista. Cada línea dice producto, lote, *Origen*, *Documento*, caducidad y *Cantidad a ubicar* con su unidad y su desglose en palés y cajas. El *Origen* es la última entrada de BC que metió el stock, y *Documento* su número (el albarán de compra, el ensamblado, el diario…); se puede filtrar por los dos:

- **Compra**: un albarán de compra.
- **Ensamblado** / **Producción**: la salida de un ensamblado o de una orden de producción.
- **Ajuste**: un ajuste positivo, desde un diario de productos o el inventario físico.
- **Traspaso**: la entrada de un pedido de transferencia desde otro almacén.
- **Devolución de venta**: mercancía que devuelve un cliente.
- **Devolución de consumo**: material que se había consumido en un ensamblado o una orden de producción y vuelve al almacén.
- **Quitado en SGA**: se sacó de su hueco (vaciar, quitar, recuento a la baja); sin documento.

Sale todo el stock de BC que no está en ninguna ubicación, lo mismo que cuentan la carga inicial y *Ubicar producto*, también lo que espera en *Ubicar recepciones* o *Ubicar ensamblados*. Se ubique desde donde se ubique, deja de salir en todas: nunca se ubica dos veces. Las columnas del cuadre (*Stock BC*, *Ubicado*, *Sin ubicar*) están ocultas; se sacan con *Personalizar*.

Los productos marcados como *Producto Tianna* y los de la categoría 820 no salen nunca. Al abrir ya sale todo lo sin ubicar del almacén por defecto; mientras calcula, la barra avanza por los lotes con algo sin ubicar (los que cuadran no se revisan). Arriba puedes acotar por *Almacén*, *Productos* (uno, un filtro como `1000..1999`, o varios marcados al pulsar la flecha) y *Clase de artículo*: al cambiarlos se vuelve a calcular solo. **Actualizar** lo recalcula con lo que haya cambiado mientras tanto.

- **Ubicar**: abre *Ubicar producto* con todo puesto.
- **Ubicar seleccionadas**: busca hueco para varias líneas a la vez (cada palé a un hueco vacío y el resto junto). Se puede simular antes. Al terminar dice lo ubicado y, de lo que no cabe, por qué.

---

## 5. Responsable de almacén

### Pilas del rol center

El grupo **Picking** del rol *Almacén SGA* cuenta, en el almacén por defecto. Al pulsar una pila se abre la pantalla que la resuelve.

| Pila | Qué cuenta |
|---|---|
| Pendientes de asignar | Órdenes que esperan preparador |
| Sin empezar / En proceso | Órdenes abiertas sin empezar o a medias |
| Envío vencido (rojo) | Órdenes sin terminar con fecha de envío hoy o antes |
| Líneas retenidas (rojo) | Líneas saltadas dos veces |
| Terminadas sin pasar al pedido (rojo) | Órdenes terminadas que no están en el pedido |
| Reposiciones pendientes | Reposiciones por hacer |
| Huecos de picking vacíos (amarillo) | Huecos de picking sin nada; al pulsar se ve qué pasa con cada uno |
| Terminadas hoy (verde) | Órdenes terminadas en la fecha de trabajo |
| Desvíos de ubicación hoy (amarillo) | Líneas recogidas hoy en un hueco distinto del propuesto |

Las pilas de órdenes no cuentan las reposiciones. Los grupos *Ubicaciones*, *Contenido* y *Actividad de hoy* resumen el estado del almacén. En *Contenido*, **Caducados o próximos a caducar** (rojo) cuenta lo ya caducado y lo que caduca dentro de los días de aviso de la configuración; al pulsarla salen esas líneas.

### Asignar y dar prioridad

**Asignar órdenes de picking SGA**, vistas *Sin asignar* y *Asignadas*:

- **Asignar a** da las seleccionadas a un preparador. **Quitar asignación** devuelve a la bolsa las que no se han empezado; una orden empezada se puede reasignar, pero no dejar sin nadie.
- **Subir prioridad** / **Bajar prioridad**: cuanto mayor, antes sale. Cambian a la vez todas las órdenes del pedido.
- **Cambiar playa**: elige la playa donde se dejan las órdenes seleccionadas. Solo cambia las que aún no se han empezado; el mensaje dice cuántas no. También está en *Órdenes de picking SGA*.

Con *Exigir asignación de picking* activada en la configuración, las órdenes nacen *Pendiente de asignar*, cada preparador solo ve las suyas y solo asignan los usuarios marcados como **Responsable picking SGA**. Sin ella, cualquiera coge la siguiente sin asignar o se la asigna.

### Líneas retenidas

Una línea saltada dos veces queda **retenida**: el preparador ya no la ve, pero conserva su reserva y la orden no se termina. Se ven en la pila, en *Líneas de picking SGA* (vista *Retenidas*) y en la vista *Con líneas retenidas* de las órdenes.

- **Contenido de la ubicación** enseña qué hay en el hueco según SGA.
- **Buscar en otra ubicación** cancela la línea y crea otras en huecos con stock, que vuelven al preparador de la orden. Si no hay stock en ningún otro hueco, queda cancelada.

### Cancelar

- Una orden: *Órdenes de picking SGA* > **Cancelar orden**. Libera lo reservado. Si ya tenía algo recogido, lo avisa y lo pasa al pedido, porque esa mercancía ya no está en su hueco.
- Una línea: en la ficha de la orden, **Cancelar línea**. Libera su reserva.

### Quién es quién

En **Configuración de usuarios**, en la línea de cada usuario:

- **Responsable picking SGA**: asigna órdenes y cambia prioridades cuando se exige asignación. Manda la casilla, no el conjunto de permisos.
- **Carretillero SGA**: recibe reposiciones y no pedidos (apartado 3).

### Etiquetas de ubicación

Cada hueco lleva su etiqueta, y el preparador la lee al recoger. Se imprimen por pasillos: en **Ubicaciones SGA**, filtra el pasillo, selecciona los huecos y pulsa **Imprimir etiquetas**.

---

## 6. Consultas y control

### ¿Dónde está el producto?

Solo consulta. Escribe el *Producto* y, si quieres, *Almacén* y *Lote*. Salen las ubicaciones donde está, por caducidad. Con *Grupo IIEE* (y sin producto) salen todas las ubicaciones con productos de ese grupo de Impuestos Especiales, con su total; el grupo es el de la ficha del producto. *Solo con cantidad disponible* oculta lo bloqueado y lo reservado. También desde la ficha o la lista de productos (**SGA** > **¿Dónde está?**), desde **Ver todas** del cuadro de ubicaciones del producto y desde la columna *Ubicado* de *Pendiente de ubicar*.

Para un palé concreto, lee su etiqueta en *SSCC*: sale dónde está y, si se ha partido, dónde están sus cajas.

### Existencias SGA en la ficha del producto

La ficha y la lista de productos llevan *Existencias SGA* al lado de *Inventario*: lo que hay del producto en ubicaciones, en unidad base. Tienen que coincidir. Si no coinciden, hay stock sin ubicar o un descuadre: mira *Pendiente de ubicar* o la conciliación. Para comparar un solo almacén, filtra la lista por almacén; sin filtro, las dos cifras suman todos los almacenes. Pulsa la cifra para ver en qué ubicaciones está.

### Ubicaciones SGA

Los huecos con su ocupación: gris vacía, verde con hueco, amarillo llena y rojo bloqueada. El *% ocupación* va en verde por debajo del 80 %, en ámbar del 80 al 99 % y en rojo desde el 100 %; sin capacidad (0, sin límite), sin color. Vistas por estado y por tipo, y *Reservadas* y *Sin tipo*. Acciones: **Cambiar en bloque**, **Imprimir etiquetas**, **Liberar reserva**, **Bloquear / desbloquear** y **Recalcular ocupación**. En la ficha, además, **Vaciar ubicación** (todo queda sin ubicar; el stock de BC no cambia), sus movimientos y el contenido (con la cantidad también en la unidad de venta, como en *Contenido de ubicaciones*), que solo se mira: se traslada y se bloquea desde *Contenido de ubicaciones*. En la lista y en la ficha, el panel *Últimos movimientos de la ubicación* enseña lo que ha entrado y lo que ha salido; lo vaciado sale como *Salida* sin destino. Desde *Consultas* solo se mira: ni esas acciones ni la ficha cambian nada; se hace desde *Configuración*.

### Contenido de ubicaciones

Qué hay en cada hueco: una línea por palé, con producto, *Grupo IIEE*, lote y SSCC. La cantidad sale en unidades base y en la unidad de venta del producto (*Cantidad (UM venta)* y *UM venta*, por ejemplo en cajas); si el producto no tiene unidad de venta en su ficha, las dos columnas de cantidad dicen lo mismo. Es para trabajar con el contenido, así que está en el menú *Almacén SGA* y no en *Consultas*.

- **Trasladar** a otra ubicación. Con *Zona destino*, propone un hueco de esa zona. Al pulsar Aceptar se registra; si no se puede (el destino no la admite, por ejemplo), sale el motivo y la ventana sigue abierta para cambiarlo.
- **Bloquear / desbloquear** una línea, por ejemplo un lote en cuarentena. Lo reservado por una orden no se puede bloquear.
- **Recontar**: escribe la *Cantidad contada* en unidades base y al pulsar Aceptar la diferencia queda registrada. Corrige solo la ubicación, no el stock de BC.
- **Quitar de la ubicación**: enseña lo que se quita, pide confirmación y las líneas seleccionadas salen enteras y quedan pendientes de ubicar. Es lo mismo que **Vaciar ubicación** de la ficha y del mapa 3D.
- **Movimientos del palé**: la historia de su SSCC. Solo se puede pulsar en las líneas con SSCC.

### Bloquear

Hay tres bloqueos, y quitar uno no quita los otros:

- La **línea** (en *Contenido de ubicaciones*): no se recoge de ella.
- La **ubicación** (*Ubicaciones SGA* o su ficha) y su **zona** (*Zonas SGA*): ni se deja ni se recoge, y en los mapas sale en rojo.

### Mapas

- **Mapa de almacén**: una rejilla por pasillo, una fila por altura y una columna por estantería, con los colores de estado y en azul (*RESERV*) las reservadas para una entrada. Pulsar una celda abre su contenido. Con *Grupo IIEE*, las ubicaciones con algún producto de ese grupo llevan ◆ delante, las demás se apagan en gris, y *Ubicaciones con el grupo* dice cuántas son.
- **Mapa 3D de almacén**: vistas *3D*, *Planta* y *Frente*. En la página, **Zona** dice qué zonas se dibujan: una, un filtro de BC (`EXT-NAC|EXT-SP`, `EXT*`, `<>PLAYA`) o varias marcadas en la lista al pulsar la flecha; en blanco, todo el almacén. El resumen de ocupación cuenta solo esas zonas. **Colorear por** estado, posición ABC, rotación ABC o caducidad. Cada bloque se llena desde abajo en su color hasta lo ocupado y lo libre queda en blanco; la vacía va entera en gris. Un fondo de pasillo va en rosa fuerte lo ocupado y rosa claro lo libre, y en *Planta* ocupa el hueco entero. En *3D*, el nombre de cada pasillo va en la cabeza de su fila, justo antes de su primera estantería; con *Buscar*, *Grupo IIEE* o *Zona* puestos, un pasillo sin ninguna ubicación que coincida no lleva nombre ni se dibujan sus fondos de pasillo (tampoco en *Planta*). El pasillo elegido se mantiene al cambiar entre *3D*, *Planta* y *Frente*; *Todos* vuelve a enseñarlos todos. **Buscar** marca en naranja un producto o una ubicación. **Grupo IIEE** lista todos los grupos de Impuestos Especiales que llevan los productos en su ficha, también los que aún no están en ninguna ubicación: un grupo nuevo sale en cuanto un producto lo tiene, al abrir el mapa o al refrescarlo. Al elegir uno se marcan en naranja las ubicaciones con productos de ese grupo, el resto se apaga y arriba sale cuántas son. Se combina con *Buscar*; al pasar el ratón por una ubicación se ven sus grupos, y en la ficha que sale, el de cada producto. **Zona** de la barra del mapa funciona igual con las zonas de las ubicaciones dibujadas: al elegir una (por ejemplo la reservada a externos `(NAC)`) se marcan en naranja sus ubicaciones, el resto se apaga sin dejar de verse y arriba sale cuántas son; así, en un pasillo con huecos de varias zonas, se ve cuáles son de cada una. Se combina con *Buscar* y *Grupo IIEE*. Con el ratón: pasar por encima enseña lo que hay, clic abre el contenido, doble clic aísla el pasillo, clic derecho vacía la ubicación y arrastrar una ubicación sobre otra de la misma zona traslada su contenido. La rueda acerca y aleja; en las tres vistas, si con el zoom no cabe, salen barras abajo y a la derecha para moverse a los lados y arriba y abajo, y **Mayús + rueda** desplaza a los lados. Al volver a abrir el mapa sale como lo dejaste: almacén, zona, pasillo y todo lo de la barra (vista, color, búsqueda, Grupo IIEE, zona resaltada, *Pasillos* y *Nº ubicación*). **Liberar filtros** lo quita todo y dibuja el almacén entero. Abierto desde *Ver en el mapa* del análisis ABC, sale con lo de esa línea y no cambia lo que tienes guardado.

### Movimientos de ubicación

Quién movió qué, cuándo y de dónde a dónde, con el *Grupo IIEE* de cada producto: filtrando por él se ve por dónde han pasado los productos de un grupo. Vistas *Traslados* y *Ajustes y recuentos*. Para un listado a medida, filtra esta lista, *Contenido de ubicaciones* o *Ubicaciones SGA* y ábrela en Excel.

### Conciliación con el stock

Compara BC con las ubicaciones. Conviene lanzarla al final del día o cuando alguien no encuentra un producto.

1. *Almacén SGA - Informes* > **Conciliar con el stock**, con el *Almacén*. Salen solo las diferencias; *Mostrar también las que cuadran* lo enseña todo.
2. El resultado queda en *Almacén SGA - Consultas* > **Conciliación con el stock**, con las vistas *Stock sin ubicar* (BC tiene más) y *Sobra en ubicaciones* (las ubicaciones tienen más). Al pulsar en *Stock BC* salen los movimientos de producto de los que sale; en *Stock SGA*, en qué ubicaciones está el lote.
3. Lo que falta, ubícalo en su sitio desde *Pendiente de ubicar*. Si no se sabe dónde está, **Regularizar en ubicación de ajustes** lo deja en la ubicación de ajustes, de la que el picking no coge. Lo que sobra no se regulariza: se recuenta.
4. **Volver a conciliar** para comprobar.

### Análisis ABC

Clasifica los productos por los palés que salen: **A** los que más, **C** los que menos. Solo observa, no cambia nada.

- **Calcular ahora** hace un cálculo nuevo; los anteriores se guardan y **Cálculos anteriores** los enseña.
- **Mostrar** filtra por clase, por los que cambian de clase o por los que están fuera de su clase.
- **Ver en el mapa** abre el mapa 3D coloreado por la clase de cada hueco, con el producto de la línea resaltado.

---

## 7. Si algo no sale

### Encontrar y ubicar

| Qué pasa | Qué hacer |
|---|---|
| *¿Dónde está el producto?* no lo encuentra | Quita *Lote* y *Almacén* y desmarca *Solo con cantidad disponible*. Si sigue sin salir, no está ubicado: búscalo en *Pendiente de ubicar*. |
| No propone una ubicación que existe | Casi siempre no tiene tipo: vista *Sin tipo* y **Cambiar en bloque**. Si lo tiene, está bloqueada, es de otro producto fijo, está reservada, no tiene sitio, no admite mezcla o espera una reposición. O la estrategia solo usa huecos vacíos (la de ensamblados, por defecto) o la ubicación fija del producto. |
| Una línea sale *No se puede ubicar* | Lee *Por qué ahí* (en *Ubicar producto*, *Motivo*): dice cuántas ubicaciones de almacenamiento y de picking hay y por qué no sirven, y al final, en *Para ubicarlo*, qué hacer. Sin tipo: ponlo. Sin espacio: libera o amplía capacidad; si dice *zonas reservadas al producto*, es su zona la que está llena: avisa al responsable. Sin palé: rellena el *Cód. palé por defecto* del producto. *Ya propuestas a otras líneas*: confirma las que tienen hueco y vuelve a proponer. Después, **Proponer** otra vez. |
| Dice que la ubicación no la admite | El mensaje dice por qué: bloqueada, reservada para otra entrada o para otro producto, no admite mezcla, o no tiene sitio. Elige otra. Si pregunta si continuar por la capacidad o porque no es la zona del producto, confirma solo si de verdad va ahí. |
| *El SSCC … ya está en la ubicación …* | Has leído la etiqueta de otro palé o la misma dos veces. Lee la del palé que ubicas o déjala en blanco. |
| Una compra no sale en *Ubicar recepciones* | Vacía fechas, producto y almacén, pon *Clase de artículo* = *Todas* y desmarca *Solo lo que falta por ubicar*. Si no entró por albarán de compra, o se registró antes de cerrar la carga inicial, ubícala desde *Pendiente de ubicar*, que enseña todo el stock sin ubicar. |
| Deshice una recepción que ya estaba ubicada | *Contenido de ubicaciones* > **Recontar** con la cantidad real. |
| Un traslado no se hizo | Lee el mensaje: el destino no la admite, es el mismo hueco o pides más de lo disponible. Desde el mapa 3D no se traslada entre zonas: usa *Contenido de ubicaciones*. |

### Ubicaciones

| Qué pasa | Qué hacer |
|---|---|
| Ha metido más de un palé en un hueco | El hueco tiene capacidad 0 (sin límite). **Quitar de la ubicación**, pon capacidad 1 y vuelve a ubicar. |
| La ocupación pasa de 100 % o sale *Llena* con sitio | **Recalcular ocupación**. Si sigue, de verdad tiene más de lo que cabe: traslada lo que sobra. |
| No deja cambiar la configuración de una ubicación | Solo se cambia vacía. Traslada o vacía su contenido; si solo quieres que no se use, bloquéala. |
| Desbloqueé un lote y sigue sin usarse | Mira también el bloqueo de la ubicación y el de su zona. |
| No deja bloquear una línea | Está reservada por una orden: cancela la orden o usa *Buscar en otra ubicación*. |

### Pedidos y picking

| Qué pasa | Qué hacer |
|---|---|
| No deja enviar el pedido | El mensaje dice por qué: lánzalo; termina o cancela su orden abierta; rellena el *Cód. palé por defecto* de los productos que dice; o ubica primero el stock. Si dice que no tiene nada pendiente de preparar, ya está todo recogido: falta pasarlo al pedido y registrar el envío. |
| El preparador no ve lo que espera | El pedido no se ha enviado, no hay stock ubicado, está bloqueado o en la ubicación de ajustes, lo tiene reservado otra orden, o la línea está retenida. |
| *Siguiente orden*: no tiene órdenes asignadas | Se exige asignación: el responsable asigna en *Asignar órdenes de picking*. |
| La orden está asignada a otro | El responsable la reasigna. |
| El responsable no puede asignar | *Configuración de usuarios* > marca **Responsable picking SGA**. |
| No puedo quitar la asignación | La orden está empezada: reasígnala. |
| La orden terminó y el pedido no tiene cantidad a enviar ni lotes | Si la línea tiene reservas por lote, anúlalas. Después **Pasar al pedido** en la orden. Se puede repetir sin duplicar nada. |
| Cambié a mano la cantidad a enviar o los lotes | Antes de registrar, **Pasar picking al pedido**. Si ya se registró, recuenta el hueco del lote que sobra y ubica el que falta. |
| Un hueco de picking vacío no tiene reposición | Mira su **Situación** en *Huecos de picking vacíos SGA*: dice por qué. Si no se rellena solo, **Reponer con**. |
| En el terminal no pasa nada al escanear | Revisa el perfil del lector (apartado 2) y que la salida por teclado esté desactivada. Solo funciona en la app de Business Central. |
| *… no es una ubicación de este almacén* | Lo leído no es una etiqueta de hueco. Lee la del hueco que tienes delante. |

### Conciliación y mapas

| Qué pasa | Qué hacer |
|---|---|
| Falta stock en las ubicaciones | Si espera en *Ubicar recepciones*, ubícalo allí. Si no, desde *Pendiente de ubicar*. Regulariza solo lo que no se sepa dónde está. |
| *Regularizar* no funciona | El mensaje dice por qué: sobra (se recuenta), está pendiente de ubicar en una entrada, falta la ubicación de ajustes en la configuración o es otro almacén distinto del de por defecto. |
| Lo regularizado está en la ubicación de ajustes | *Contenido de ubicaciones*, filtra la de ajustes y **Trasladar** a su hueco. |
| La conciliación tarda | Indica el almacén y filtra los productos. |
| El mapa no dibuja todas las estanterías | La rejilla llega a 32 estanterías: usa el mapa 3D. Las ubicaciones con un código distinto de `101-15-03` no salen en ningún mapa. |
| El mapa 3D sale en blanco | Elige el almacén y pulsa **Liberar filtros**. |
