namespace AntonioNadal.SGA;

using Microsoft.Foundation.NoSeries;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Location;
using System.Environment;
using System.Utilities;

/// <summary>
/// Table Config. SGA (ID 51104).
/// Configuración única del módulo SGA.
///
/// Los campos de estrategia y de confirmación por escaneo se configuran aquí en la Fase 1
/// y los consumen los motores de ubicación y picking (Fase 2) y las páginas de PDA (Fase 3).
/// </summary>
table 51104 "Config. SGA"
{
    Caption = 'Configuración SGA';
    DataClassification = ToBeClassified;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Clave primaria';
            DataClassification = ToBeClassified;
        }
        field(10; "Almacen por Defecto"; Code[10])
        {
            Caption = 'Almacén por defecto';
            DataClassification = ToBeClassified;
            TableRelation = Location;
            ToolTip = 'Almacén que se propone en las consultas y el mapa, y sobre el que se resuelven las ubicaciones por defecto de esta configuración.';

            trigger OnValidate()
            var
                rZona: Record "Zona SGA";
                rUbicacionSGA: Record "Ubicacion SGA";
            begin
                // La zona, la ubicación de ajustes y la playa son de un almacén: si no son del
                // nuevo, se vacían para que no queden apuntando al anterior.
                if "Zona por Defecto" <> '' then
                    if not rZona.Get("Almacen por Defecto", "Zona por Defecto") then
                        "Zona por Defecto" := '';
                if "Ubic. Ajustes" <> '' then
                    if not rUbicacionSGA.Get("Almacen por Defecto", "Ubic. Ajustes") then
                        "Ubic. Ajustes" := '';
                if "Playa por Defecto" <> '' then
                    if not rZona.Get("Almacen por Defecto", "Playa por Defecto") then
                        "Playa por Defecto" := '';
            end;
        }
        field(12; "Zona por Defecto"; Code[10])
        {
            Caption = 'Zona por defecto';
            DataClassification = ToBeClassified;
            TableRelation = "Zona SGA".Code where("Cod. Almacen" = field("Almacen por Defecto"));
            ToolTip = 'Zona con la que se abre el mapa 3D. En blanco, el mapa enseña todo el almacén.';
        }

        field(24; "Ubic. Ajustes"; Code[20])
        {
            Caption = 'Ubic. ajustes';
            DataClassification = ToBeClassified;
            TableRelation = "Ubicacion SGA"."Cod. Bin" where("Cod. Almacen" = field("Almacen por Defecto"));
            ToolTip = 'Ubicación contrapartida de los ajustes y descuadres detectados en la conciliación.';
        }
        field(25; "Playa por Defecto"; Code[10])
        {
            Caption = 'Playa por defecto';
            DataClassification = ToBeClassified;
            TableRelation = "Zona SGA".Code where("Cod. Almacen" = field("Almacen por Defecto"),
                                                  Playa = const(true));
            ToolTip = 'Playa (zona marcada Playa) con la que nacen las órdenes de picking de venta del almacén por defecto. La PDA la indica en cada línea y al terminar. Se cambia por orden con Cambiar playa antes de empezar a prepararla.';
        }
        field(30; "Estrategia Ubicacion"; Enum "Estrategia Ubicacion SGA")
        {
            Caption = 'Estrategia ubicación';
            DataClassification = ToBeClassified;
            ToolTip = 'Política con la que se decide dónde colocar la mercancía que entra. Se aplica primero en las ubicaciones de almacenamiento y, si no queda sitio, en las de picking.';
        }
        field(34; "Estrategia Ubic. Ensamblados"; Enum "Estrategia Ubicacion SGA")
        {
            Caption = 'Estrategia ubicación ensamblados';
            DataClassification = ToBeClassified;
            InitValue = "Solo Hueco Vacio";
            ToolTip = 'Cómo se propone el hueco para lo que sale de un ensamblado. Por defecto solo huecos vacíos; cámbielo si prefiere la misma estrategia que el resto de entradas.';
        }
        field(35; "Estrategia Ubic. Compras"; Enum "Estrategia Ubicacion SGA")
        {
            Caption = 'Estrategia ubicación compras';
            DataClassification = ToBeClassified;
            ToolTip = 'Cómo se propone el hueco para lo que llega en una recepción de compra. Por defecto la estándar: la casa del producto, si no consolidar y si no el primer hueco libre.';
        }
        field(31; "Estrategia Picking"; Enum "Estrategia Picking SGA")
        {
            Caption = 'Estrategia picking';
            DataClassification = ToBeClassified;
            ToolTip = 'Orden en que se coge el stock (FEFO, FIFO…), dentro de cada paso del picking: palés completos de almacenamiento, picking y lo que falte de almacenamiento. Es también el orden con que las reposiciones eligen qué traer de almacenamiento.';
        }
        field(32; "Dias Aviso Caducidad"; Integer)
        {
            Caption = 'Días de aviso de caducidad';
            DataClassification = ToBeClassified;
            InitValue = 30;
            MinValue = 0;
            ToolTip = 'Cuántos días antes de caducar empieza a avisar la pila "Caducados o próximos a caducar". Con 0, solo avisa de lo ya caducado. Lo caducado no se coge en el picking ni en las reposiciones.';
        }
        field(40; "Control Capacidad"; Enum "Control Capacidad SGA")
        {
            Caption = 'Control capacidad';
            DataClassification = ToBeClassified;
            InitValue = Bloquear;
            ToolTip = 'Qué hacer cuando una entrada supera la capacidad de una ubicación que tiene "Control capacidad" = Según configuración: bloquearla, o avisar y dejar seguir si se confirma. Cada ubicación puede llevar el suyo. La capacidad se controla siempre.';
        }
        field(41; "Permitir Cantidad Negativa"; Boolean)
        {
            Caption = 'Permitir cantidad negativa';
            DataClassification = ToBeClassified;
            ToolTip = 'Si está activo, se admite sacar de una ubicación más de lo que consta. Solo para arranques con datos incompletos.';
        }
        field(42; "Exigir Confirmar Ubicacion"; Boolean)
        {
            Caption = 'Exigir confirmar ubicación';
            DataClassification = ToBeClassified;
            InitValue = true;
            ToolTip = 'En Ubicar producto, obliga a escanear la etiqueta del hueco en el que se deja cada línea ("Ubicación leída") antes de confirmarla. El picking pide siempre la ubicación de la que recoge, leída de la etiqueta del hueco.';
        }
        field(43; "Permitir Desvio Ubicacion"; Boolean)
        {
            Caption = 'Permitir desvío ubicación';
            DataClassification = ToBeClassified;
            InitValue = true;
            ToolTip = 'Permite al operario dejar o coger la mercancía en una ubicación distinta de la sugerida, quedando registrado el desvío.';
        }
        field(45; "Exigir Asignacion Picking"; Boolean)
        {
            Caption = 'Exigir asignación de picking';
            DataClassification = ToBeClassified;
            ToolTip = 'Si está activo, las órdenes de picking nacen pendientes de asignar y solo las puede preparar el preparador al que un responsable se las asigne en "Asignar órdenes de picking". Si no, cada preparador coge la siguiente sin asignar.';
        }
        field(50; "Nos. Orden SGA"; Code[20])
        {
            Caption = 'Nºs orden SGA';
            DataClassification = ToBeClassified;
            TableRelation = "No. Series";
            ToolTip = 'Serie numérica de las órdenes de picking y de reposición.';
        }
        field(71; "Ult. Mov. Carga Inicial"; Integer)
        {
            Caption = 'Último mov. carga inicial';
            DataClassification = SystemMetadata;
            ToolTip = 'Último movimiento de producto de Business Central al cerrar la carga inicial (acción Cerrar carga inicial). Las recepciones, los ensamblados y las tareas de producción registrados hasta él ya formaban parte del stock que se intentó ubicar: no salen para ubicar, y lo que no se pudo ubicar está en Pendiente de ubicar. 0, sin cerrar: mientras dura la carga no sale ninguna entrada registrada y todo se ubica desde Pendiente de ubicar.';
            MinValue = 0;
        }
        field(80; "Dias Analisis ABC"; Integer)
        {
            Caption = 'Días de ventas del análisis ABC';
            DataClassification = ToBeClassified;
            InitValue = 90;
            MinValue = 1;
            ToolTip = 'Cuántos días de ventas, contando hasta hoy, se miran para clasificar los productos por rotación.';
        }
        field(81; "Corte ABC Clase A"; Decimal)
        {
            Caption = 'Clase A: del 0 % hasta (%)';
            DataClassification = ToBeClassified;
            InitValue = 80;
            MinValue = 1;
            MaxValue = 100;
            DecimalPlaces = 0 : 1;
            ToolTip = 'Los productos se ordenan de más a menos palés salidos y se van sumando. Son A los que se suman desde el 0 % hasta este % acumulado. Con 80, los A mueven el 80 % de los palés.';
        }
        field(82; "Corte ABC Clase B"; Decimal)
        {
            Caption = 'Clase B: desde la A hasta (%)';
            DataClassification = ToBeClassified;
            InitValue = 95;
            MinValue = 1;
            MaxValue = 100;
            DecimalPlaces = 0 : 1;
            ToolTip = 'Son B los productos que siguen a los A, desde el corte de la A hasta este % acumulado; el resto, hasta el 100 %, son C. Es acumulado, así que no puede ser menor que el de la A. Con A 80 y B 95: A mueven el 80 %, B el 15 % y C el 5 %.';
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }

    /// <summary>
    /// Devuelve la configuración, creándola vacía la primera vez.
    /// </summary>
    procedure ObtenerConfig()
    begin
        if not Get() then begin
            Init();
            Insert(true);
        end;
    end;

    /// <summary>
    /// Da la carga inicial por terminada, se haya hecho como se haya hecho (proceso de carga,
    /// Ubicar producto, alta desde la PDA...): guarda como corte el último movimiento de producto
    /// de BC. Lo registrado hasta él ya era stock que se ha intentado ubicar, y Cod. "Gestion
    /// Entradas SGA" no lo vuelve a pedir; lo que no se ubicó queda en Pendiente de ubicar. Es el
    /// arranque de SGA: prepara la empresa (Cod. "Arranque SGA") y, si falta configuración, no
    /// cierra. Pide confirmación; se puede repetir y el corte avanza.
    /// </summary>
    procedure CerrarCargaInicial()
    var
        rItemLedgEntry: Record "Item Ledger Entry";
        cArranque: Codeunit "Arranque SGA";
        cConfirmMgt: Codeunit "Confirm Management";
        resumen: Text;
        CerrarQst: Label 'Se da la carga inicial por terminada: las recepciones, los ensamblados y las tareas de producción registrados hasta ahora no volverán a salir para ubicar, y lo que siga sin ubicar quedará solo en Pendiente de ubicar. También se ponen en marcha las tareas de SGA de la cola de proyectos. ¿Desea continuar?';
        CerradaMsg: Label 'Carga inicial cerrada en el movimiento %1.\%2', Comment = '%1 = nº de movimiento de producto, %2 = qué se ha hecho con las tareas de la cola';
    begin
        ComprobarContenidoCargado('');
        if not cConfirmMgt.GetResponseOrDefault(CerrarQst, false) then
            exit;
        resumen := cArranque.PrepararSGA();
        ObtenerConfig();
        rItemLedgEntry.SetLoadFields("Entry No.");
        if rItemLedgEntry.FindLast() then;
        "Ult. Mov. Carga Inicial" := rItemLedgEntry."Entry No.";
        Modify();
        Message(CerradaMsg, "Ult. Mov. Carga Inicial", resumen);
    end;

    /// <summary>
    /// Lo que solo vale para preparar y repetir pruebas (Inicializar contenido, Carga inicial de
    /// contenido, Preparar prueba de entrada manual) solo se deja en un sandbox: en producción no
    /// se ve ni se ejecuta.
    /// </summary>
    procedure EsEntornoPruebas(): Boolean
    var
        EnvironmentInformation: Codeunit "Environment Information";
    begin
        exit(EnvironmentInformation.IsSandbox());
    end;

    procedure ComprobarEntornoPruebas()
    var
        SoloPruebasErr: Label 'Esta acción solo se puede usar en un entorno de pruebas.';
    begin
        if not EsEntornoPruebas() then
            Error(SoloPruebasErr);
    end;

    /// <summary>
    /// Vuelve a abrir la carga inicial (corte a 0). Lo hace Inicializar contenido del almacén
    /// entero, que deja SGA como antes de la carga, para poder repetir la puesta en marcha.
    /// </summary>
    procedure ReabrirCargaInicial()
    begin
        ObtenerConfig();
        "Ult. Mov. Carga Inicial" := 0;
        Modify();
    end;

    /// <summary>
    /// Orden de la puesta en marcha: los pasos que rehacen el contenido (Carga inicial de
    /// contenido, Preparar prueba de entrada manual) solo valen antes de cerrar la carga
    /// inicial. Para repetirlos, Inicializar contenido del almacén entero la reabre.
    /// </summary>
    procedure ComprobarCargaAbierta()
    var
        CargaCerradaErr: Label 'La carga inicial ya está cerrada (movimiento %1). Este paso solo se puede hacer antes de cerrarla. En un entorno de pruebas, para repetir la puesta en marcha, inicialice el contenido del almacén entero: la vuelve a abrir.', Comment = '%1 = nº de movimiento de producto del cierre';
    begin
        ObtenerConfig();
        if "Ult. Mov. Carga Inicial" <> 0 then
            Error(CargaCerradaErr, "Ult. Mov. Carga Inicial");
    end;

    /// <summary>
    /// Orden de la puesta en marcha: lo que trabaja sobre lo ubicado (Preparar prueba de entrada
    /// manual, Simular paso a lotes, Cerrar carga inicial) pide que haya contenido en SGA, de la
    /// carga inicial o de la entrada manual. prm_Almacen en blanco: en cualquier almacén.
    /// </summary>
    procedure ComprobarContenidoCargado(prm_Almacen: Code[10])
    var
        rContenido: Record "Contenido Ubicacion SGA";
        SinContenidoErr: Label 'No hay nada ubicado en SGA. Antes hay que hacer la carga inicial de contenido o la entrada manual.';
        SinContenidoAlmacenErr: Label 'No hay nada ubicado en SGA en el almacén %1. Antes hay que hacer la carga inicial de contenido o la entrada manual.', Comment = '%1 = almacén';
    begin
        if prm_Almacen <> '' then
            rContenido.SetRange("Cod. Almacen", prm_Almacen);
        if not rContenido.IsEmpty() then
            exit;
        if prm_Almacen = '' then
            Error(SinContenidoErr);
        Error(SinContenidoAlmacenErr, prm_Almacen);
    end;

    /// <summary>
    /// Usuario de la sesión tal como lo guardan los campos de usuario de SGA (Code[50]).
    /// </summary>
    procedure UsuarioActual() usuario: Code[50]
    begin
        usuario := CopyStr(UserId(), 1, MaxStrLen(usuario));
    end;

    /// <summary>
    /// El almacén indicado o, si viene en blanco, el almacén por defecto de la configuración.
    /// </summary>
    procedure AlmacenODefecto(prm_Almacen: Code[10]): Code[10]
    begin
        if prm_Almacen <> '' then
            exit(prm_Almacen);
        // Con la configuración ya leída no se vuelve a leer.
        if "Almacen por Defecto" = '' then
            ObtenerConfig();
        exit("Almacen por Defecto");
    end;

    /// <summary>
    /// Regla de desvío: dejar o coger en una ubicación distinta de la propuesta solo se admite
    /// con "Permitir Desvio Ubicacion". Ir a la propuesta siempre está permitido. Cada llamador
    /// decide qué hace si no se permite (error o aviso). Trabaja sobre la configuración ya
    /// leída con ObtenerConfig, para no volver a leerla en cada línea de un bucle.
    /// </summary>
    procedure DesvioPermitido(prm_Propuesta: Code[20]; prm_Confirmada: Code[20]): Boolean
    begin
        exit("Permitir Desvio Ubicacion" or (prm_Confirmada = prm_Propuesta));
    end;

    /// <summary>
    /// Qué parte de los palés salidos mueve cada clase con los cortes actuales, que son
    /// acumulados: con 80 y 95, "A 80 % · B 15 % · C 5 %".
    /// </summary>
    procedure DistribucionABC(): Text
    var
        DistribucionABCLbl: Label 'A %1 % · B %2 % · C %3 %', Comment = '%1 = parte de la A, %2 = parte de la B, %3 = parte de la C';
        CortesABCMalLbl: Label 'El corte de la B tiene que ser mayor o igual que el de la A.';
    begin
        if "Corte ABC Clase B" < "Corte ABC Clase A" then
            exit(CortesABCMalLbl);
        exit(StrSubstNo(DistribucionABCLbl, "Corte ABC Clase A", "Corte ABC Clase B" - "Corte ABC Clase A", 100 - "Corte ABC Clase B"));
    end;
}
