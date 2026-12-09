# SGA — Resumen para dirección de proyecto

SGA es el módulo de gestión de ubicaciones del almacén dentro de Business Central. Documentos: [manual de usuario](MANUAL_USUARIO_SGA.md), [manual de implantación](MANUAL_IMPLANTACION_SGA.md) y [documentación técnica](DOCUMENTACION_TECNICA_SGA.md), que incluye la arquitectura y las decisiones de almacén.

## Qué resuelve

- **Dónde está cada cosa**: qué producto, lote, caducidad y palé (SSCC) hay en cada hueco, con mapa, mapa 3D y búsqueda, también de un palé por su SSCC.
- **Dónde dejar lo que entra**: propone el hueco para compras, ensamblados y palés de la línea, y registra lo que confirma el operario.
- **De dónde coger lo que sale**: cada pedido de venta se convierte en una orden de picking con el recorrido, el lote y la cantidad; lo recogido vuelve solo al pedido.
- **Reposición del picking**: planifica traer mercancía de almacenamiento a picking.
- **Control**: diario de movimientos que no se edita, conciliación diaria contra el stock de BC, recuentos y bloqueos.

## Qué no resuelve

- **No sustituye el stock de BC**: BC sigue mandando en cantidades, lotes y contabilidad. SGA solo dice dónde está.
- **No lleva los productos Tianna ni los de la categoría 820**: ni se ubican ni se preparan.
- **No ubica al registrar**: las compras y ensamblados se ubican después, al confirmarlo el operario. Así un hueco lleno nunca impide registrar un albarán.
- **No crea solo la orden de picking**: oficina la envía desde el pedido lanzado.
- **No regulariza excesos**: si las ubicaciones tienen más que BC, se recuenta a mano.
- **No usa los documentos de almacén estándar de BC** (picking, envíos y movimientos de almacén) **ni sus ubicaciones**: los huecos son de SGA, y el almacén no necesita *Ubicación obligatoria*.

## Flujos principales

| Flujo | En una frase |
|---|---|
| Puesta en marcha | Se generan las ubicaciones con tipo y capacidad, se imprimen sus etiquetas y se da de alta el stock a mano (*Ubicar producto*, *Alta de stock* en la PDA) y se cierra la carga inicial. La carga inicial automática y la inicialización son solo para entornos de prueba. |
| Recepción de compra | Tras registrar el albarán, *Ubicar recepciones* propone un hueco por línea y el operario confirma. |
| Producción | *Imprimir y ubicar palés* ubica cada palé al imprimir su etiqueta; lo que falte sale en *Pendiente de ubicar* (*Ubicar ensamblados* está oculta por ahora). |
| Venta | Oficina envía el pedido a picking, el preparador recoge línea a línea y lo deja en la playa de la orden (una por defecto, cambiable antes de empezar), y la cantidad a enviar y los lotes pasan solos al pedido. |
| PDA | En la app móvil de BC, con el rol *Preparador SGA (PDA)*: lee la ubicación de la etiqueta del hueco y la línea se confirma sola. |
| Asignación del trabajo | Un responsable asigna órdenes y prioridades; los carretilleros reciben las reposiciones y los preparadores los pedidos. |
| Control | La conciliación compara cada día ubicaciones contra stock de BC; las diferencias se corrigen con recuento o regularización. |

## Cómo se decide dónde va la mercancía

- Cada ubicación es de **Almacenamiento** (reserva), **Picking** (de donde se prepara) o **sin tipo** (muelles, ajustes: nunca se proponen).
- Lo que entra va **primero a almacenamiento**; a picking solo si no queda sitio.
- La capacidad se mide en **palés**, con el palé por defecto de cada producto. Una cantidad se desglosa en palés completos, cada uno a su hueco, y un resto.
- **Todo palé lleva su SSCC**: el de su etiqueta (proveedor o producción) o uno nuevo si no la trae. Las cajas sueltas siguen siendo de su palé aunque cambien de hueco.
- Una **zona reservada** (por clase de artículo y, solo en productos externos, texto de la descripción: `(NAC)` con precinto, `(SP)` sin precinto) recibe solo sus productos, y esos productos solo van a ella; si se llena, se avisa. En los productos propios la descripción no cuenta nunca. Dejarlo a mano fuera de su zona pide confirmación.
- Dentro de cada tipo, el orden lo da la **estrategia** de la configuración. Para producción, el **primer hueco vacío** siguiendo el recorrido; para compras, la casa del producto, si no junto a lo que ya hay y si no el primer hueco libre.
- Al recoger se coge primero lo que antes caduca, y lo que no tiene caducidad por antigüedad (FEFO, configurable); lo caducado no se coge y una pila avisa de lo que va a caducar; palés enteros de almacenamiento si el pedido llega a un palé, y lo demás de picking.

## Cómo se repone el picking

- En cuanto una ubicación de picking se queda **a cero** de un producto, por el movimiento que sea, se planifica sola su **reposición** desde almacenamiento.
- *Planificar reposiciones* (a mano o programado) rellena además los huecos de picking vacíos con su producto fijo o el último que tuvieron, y lleva a picking los productos que no tienen nada allí, los de más rotación primero.
- *Huecos de picking vacíos SGA* enseña cada hueco vacío y qué pasará con él, y deja elegir a mano con qué producto se rellena.
- Se trae **un palé como mucho**, a la misma ubicación de picking o a otra con sitio, que queda guardada para ese producto.
- Se prepara como un picking: los usuarios marcados como **Carretillero SGA** las reciben con *Siguiente orden*.
- **Coste aceptado**: entre que se vacía el picking y llega la reposición, una venta de ese producto coge de almacenamiento.

## Estado

**Hecho** (desarrollado y documentado):

- Ubicaciones, zonas (también reservadas a unos productos), generación, etiquetas de ubicación y cambio en bloque.
- Carga inicial con simulación, *Pendiente de ubicar* e inicialización.
- Entradas: recepciones de compra, ensamblados y palés de la línea.
- Picking de venta completo: envío, asignación, prioridades, preparación, lectura de ubicación y paso al pedido.
- Picking con PDA: escáner integrado en la app móvil de BC, confirmación de la línea al leer la ubicación y rol propio.
- Reposiciones y asignación a preparadores y carretilleros.
- Consultas, mapa, mapa 3D con traslados arrastrando, conciliación, recuento y análisis ABC.

**Pendiente de probar en sandbox**:

- Registrar el envío de un pedido pasado desde picking con producto con lote, y con líneas en cajas (redondeos).
- Envío parcial y nueva orden del mismo pedido.
- PDA real: lectura por intent en el terminal (Zebra DataWedge u otro), lectura de las etiquetas de ubicación y confirmación automática.
- Almacenes con envío de almacén obligatorio: ahí el paso al pedido no sirve tal cual.
- Que el palé de una tarea pase a su ensamblado registrado y que *Ubicar ensamblados* pida solo lo que falta.
- Recepciones deshechas del todo o en parte.
- Etiquetas de ubicación en la impresora real (lectura del código de barras).
- SSCC: lectura de la etiqueta del palé del proveedor al ubicar recepciones.
- Zonas reservadas: externos `(NAC)` y `(SP)` en su pasillo al ubicar recepciones y en la carga inicial, el aviso con la zona llena y la confirmación al dejarlo a mano fuera.

## Pendiente

- **Etiqueta del palé con el SSCC que guarda SGA.** Con BarTender coinciden; la etiqueta A5 (Sandbox) genera el suyo. Falta imprimir etiqueta a los palés que reciben un SSCC nuevo (sin etiqueta del proveedor).
- **SSCC del stock que ya está en el almacén.** En pruebas se carga con la carga inicial, sin SSCC. Para producción, por decidir; se puede meter en *Ubicar producto*, y *Ubicar seleccionadas* da un SSCC nuevo a cada palé.
- **Palé sin SSCC leído en *Ubicar producto* y *Ubicar ensamblados*.** Por decidir si se exige la etiqueta o se genera un SSCC nuevo (lo que hace ahora).

## Decisiones abiertas

1. **Reponer por mínimo en vez de al vaciarse.** Evitaría coger de almacenamiento mientras llega la reposición, a cambio de poner cantidad mínima y máxima en cada hueco de picking.
2. **Qué productos reponer primero cuando no hay picking para todos.** Se planifican en el orden en que salen; el que no encuentra hueco se queda sin planificar.