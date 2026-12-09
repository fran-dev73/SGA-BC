namespace AntonioNadal.SGA;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;

/// <summary>
/// Table Contenido Ubicacion SGA (ID 51102).
/// Estado actual del almacén: qué producto, lote y unidad de medida hay
/// ahora mismo en cada ubicación, de qué palé (SSCC) y en qué cantidad. Dos palés del mismo
/// lote en un hueco son dos líneas.
///
/// Es una capa de detalle sobre el stock de BC, no un stock paralelo: la cantidad total
/// la siguen gobernando los movimientos de producto. Un traslado entre ubicaciones
/// mueve filas de esta tabla y NO genera movimiento de producto.
///
/// Solo escribe en ella Cod. "Gestion Contenido SGA". Los triggers lo imponen para que
/// el estado de ocupación y el diario de movimientos no puedan quedar descuadrados.
/// </summary>
table 51102 "Contenido Ubicacion SGA"
{
    Caption = 'Contenido ubicación SGA';
    DataClassification = ToBeClassified;
    LookupPageId = "Contenido Ubicaciones SGA";
    DrillDownPageId = "Contenido Ubicaciones SGA";

    fields
    {
        field(10; "Cod. Almacen"; Code[10])
        {
            Caption = 'Cód. almacén';
            DataClassification = ToBeClassified;
            TableRelation = Location;
        }
        field(20; "Cod. Bin"; Code[20])
        {
            Caption = 'Cód. ubicación';
            DataClassification = ToBeClassified;
            TableRelation = "Ubicacion SGA"."Cod. Bin" where("Cod. Almacen" = field("Cod. Almacen"));
        }
        field(30; "No. Producto"; Code[20])
        {
            Caption = 'Nº producto';
            DataClassification = ToBeClassified;
            TableRelation = Item;
        }
        field(50; "No. Lote"; Code[50])
        {
            Caption = 'Nº lote';
            DataClassification = ToBeClassified;
        }
        field(55; SSCC; Code[20])
        {
            Caption = 'SSCC';
            DataClassification = ToBeClassified;
            ToolTip = 'Código del palé (SSCC) al que pertenece la mercancía. Las cajas sueltas de un palé llevan el SSCC de su palé, así que un mismo SSCC puede estar en varias ubicaciones.';
        }
        field(60; "Cod. Unidad Medida"; Code[10])
        {
            Caption = 'Cód. unidad medida';
            DataClassification = ToBeClassified;
            TableRelation = "Item Unit of Measure".Code where("Item No." = field("No. Producto"));
        }
        field(72; "Cantidad Base"; Decimal)
        {
            Caption = 'Cantidad (UM base)';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            Editable = false;
            ToolTip = 'Cantidad convertida a la unidad de medida base. Es la cantidad con la que se compara contra el stock de BC.';
        }
        field(80; "Cantidad Reservada"; Decimal)
        {
            Caption = 'Cantidad reservada';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            Editable = false;
            ToolTip = 'Cantidad base ya comprometida por órdenes de picking pendientes.';
        }
        field(81; "Cantidad Disponible"; Decimal)
        {
            Caption = 'Cantidad disponible';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            Editable = false;
            ToolTip = 'Cantidad base libre para recoger: cantidad menos reservada.';
        }
        field(90; "Fecha Caducidad"; Date)
        {
            Caption = 'Fecha caducidad';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Caducidad del lote, la de BC. Con la estrategia de picking FEFO, sale antes la más próxima. Lo caducado no se coge en el picking ni en las reposiciones.';
        }
        field(100; "Fecha Entrada"; DateTime)
        {
            Caption = 'Fecha entrada';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Fecha y hora en que la mercancía entró en el almacén. Un traslado o una reposición conservan la que traía. Con la estrategia de picking FIFO se recoge primero la más antigua.';
        }
        field(101; "Fecha Ultima Salida"; DateTime)
        {
            Caption = 'Fecha última salida';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(110; Bloqueado; Boolean)
        {
            Caption = 'Bloqueado';
            DataClassification = ToBeClassified;
            ToolTip = 'Impide que el motor de picking proponga esta línea de contenido.';
        }
        field(111; "Motivo Bloqueo"; Text[50])
        {
            Caption = 'Motivo bloqueo';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Quién bloqueó la línea y cuándo. Se borra al desbloquearla.';
        }
        field(120; Descripcion; Text[100])
        {
            Caption = 'Descripción';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup(Item.Description where("No." = field("No. Producto")));
        }
        field(121; "UM Venta"; Code[10])
        {
            Caption = 'UM venta';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup(Item."Sales Unit of Measure" where("No." = field("No. Producto")));
            ToolTip = 'Unidad de medida de venta del producto (la de su ficha), por ejemplo la caja.';
        }
        field(122; "Grupo IIEE"; Code[20])
        {
            Caption = 'Grupo IIEE';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup(Item."Grupo IIEE" where("No." = field("No. Producto")));
            ToolTip = 'Grupo de Impuestos Especiales (IIEE/SILICIE) del producto, el de su ficha.';
        }
        field(130; "Cod. Zona SGA"; Code[10])
        {
            Caption = 'Cód. zona';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup("Ubicacion SGA"."Cod. Zona SGA" where("Cod. Almacen" = field("Cod. Almacen"),
                                                                       "Cod. Bin" = field("Cod. Bin")));
        }
        field(131; "Tipo Ubicacion"; Enum "Tipo Ubicacion SGA")
        {
            Caption = 'Tipo ubicación';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup("Ubicacion SGA"."Tipo Ubicacion" where("Cod. Almacen" = field("Cod. Almacen"),
                                                                        "Cod. Bin" = field("Cod. Bin")));
        }
        field(132; "Secuencia Picking"; Integer)
        {
            Caption = 'Secuencia picking';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup("Ubicacion SGA"."Secuencia Picking" where("Cod. Almacen" = field("Cod. Almacen"),
                                                                           "Cod. Bin" = field("Cod. Bin")));
        }
    }

    keys
    {
        key(PK; "Cod. Almacen", "Cod. Bin", "No. Producto", "No. Lote", "Cod. Unidad Medida", SSCC)
        {
            Clustered = true;
        }
        key(Pale; SSCC, "Cod. Almacen")
        {
        }
        key(Ubicacion; "Cod. Almacen", "Cod. Bin")
        {
            SumIndexFields = "Cantidad Base";
        }
        key(Producto; "No. Producto", "Cod. Almacen", "No. Lote")
        {
            SumIndexFields = "Cantidad Base";
        }
        key(FEFO; "Cod. Almacen", "No. Producto", Bloqueado, "Fecha Caducidad", "Cod. Bin")
        {
        }
        key(Lote; "No. Lote", "No. Producto", "Cod. Almacen")
        {
            SumIndexFields = "Cantidad Base";
        }
        key(Antiguedad; "Cod. Almacen", "No. Producto", "Fecha Entrada")
        {
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Cod. Bin", "No. Producto", "No. Lote", SSCC, "Cantidad Base")
        {
        }
        fieldgroup(Brick; "Cod. Bin", "No. Producto", Descripcion, "No. Lote", SSCC, "Cantidad Base")
        {
        }
    }

    trigger OnInsert()
    begin
        TestEscrituraAutorizada();
    end;

    trigger OnModify()
    begin
        TestEscrituraAutorizada();
    end;

    trigger OnDelete()
    begin
        TestEscrituraAutorizada();
    end;

    trigger OnRename()
    var
        RenombrarContenidoErr: Label 'No se puede renombrar el contenido de una ubicación. Use un traslado.';
    begin
        Error(RenombrarContenidoErr);
    end;

    var
        EscrituraAutorizada: Boolean;

    /// <summary>
    /// Habilita la escritura de esta instancia del registro. La invoca únicamente
    /// Cod. "Gestion Contenido SGA" justo antes de insertar, modificar o eliminar.
    /// </summary>
    procedure AutorizarEscritura()
    begin
        EscrituraAutorizada := true;
    end;

    local procedure TestEscrituraAutorizada()
    var
        ModificacionNoAutorizadaErr: Label 'El contenido de ubicación solo se puede modificar desde la gestión de contenido SGA, para que la ocupación y el histórico de movimientos no queden descuadrados.';
    begin
        if not EscrituraAutorizada then
            Error(ModificacionNoAutorizadaErr);
    end;

    /// <summary>
    /// Recalcula la cantidad disponible: la base menos la reservada.
    /// </summary>
    procedure ActualizarCantidades()
    begin
        "Cantidad Disponible" := "Cantidad Base" - "Cantidad Reservada";
    end;

    /// <summary>
    /// La cantidad de la línea en la unidad de venta del producto ("UM Venta", que tiene que
    /// venir calculado: las páginas lo piden con SetAutoCalcFields), por ejemplo en cajas. Sin
    /// unidad de venta en la ficha, en unidades base. prm_UM es la instancia de la página, que
    /// guarda el factor de cada producto y unidad ya leído.
    /// </summary>
    procedure CantidadEnUMVenta(var prm_UM: Codeunit "Unidades Producto SGA"): Decimal
    begin
        exit(prm_UM.DesdeBase("No. Producto", "UM Venta", "Cantidad Base"));
    end;

    /// <summary>
    /// Expresión de estilo para las páginas de contenido: en rojo lo bloqueado y lo caducado.
    /// </summary>
    procedure EstiloContenido(): Text
    begin
        if Bloqueado or (("Fecha Caducidad" <> 0D) and ("Fecha Caducidad" < WorkDate())) then
            exit('Unfavorable');

        if "Cantidad Reservada" > 0 then
            exit('Ambiguous');

        exit('Standard');
    end;

    /// <summary>
    /// Deja solo el contenido que se puede coger de un producto en un almacén (FiltrarCogible).
    /// Es el filtro de partida del picking y de las reubicaciones.
    /// </summary>
    procedure FiltrarDisponible(prm_Almacen: Code[10]; prm_Producto: Code[20])
    begin
        SetRange("Cod. Almacen", prm_Almacen);
        SetRange("No. Producto", prm_Producto);
        FiltrarCogible();
    end;

    /// <summary>
    /// Deja solo las líneas que se pueden coger: sin bloquear, con algo disponible y sin caducar
    /// (sin caducidad o que caduca hoy o después). Lo caducado se queda en su ubicación hasta
    /// que alguien decida qué hacer con ello. QuitarFiltroCogible lo deshace.
    /// </summary>
    procedure FiltrarCogible()
    begin
        SetRange(Bloqueado, false);
        SetFilter("Cantidad Disponible", '>%1', 0);
        SetFilter("Fecha Caducidad", '%1|%2..', 0D, WorkDate());
    end;

    /// <summary>
    /// Quita los filtros de FiltrarCogible.
    /// </summary>
    procedure QuitarFiltroCogible()
    begin
        SetRange(Bloqueado);
        SetRange("Cantidad Disponible");
        SetRange("Fecha Caducidad");
    end;

    /// <summary>
    /// Deja solo el contenido de una ubicación.
    /// </summary>
    procedure FiltrarUbicacion(prm_Almacen: Code[10]; prm_Ubicacion: Code[20])
    begin
        SetRange("Cod. Almacen", prm_Almacen);
        SetRange("Cod. Bin", prm_Ubicacion);
    end;

    /// <summary>
    /// Si se puede coger de esta línea: su ubicación y la zona de la ubicación no están
    /// bloqueadas (EsUtilizable) y, para un picking de venta, no es la ubicación de ajustes,
    /// donde lo regularizado es una diferencia y no mercancía que se pueda recoger. Completa a
    /// FiltrarDisponible, que solo puede filtrar por campos de la propia línea.
    /// </summary>
    procedure SePuedeCoger(prm_UbicAjustes: Code[20]; var prm_Utilizables: Dictionary of [Text, Boolean]) utilizable: Boolean
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        clave: Text;
    begin
        // prm_UbicAjustes: la de la configuración para un picking de venta; en blanco si se
        // puede coger de ella (reubicaciones).
        if (prm_UbicAjustes <> '') and ("Cod. Bin" = prm_UbicAjustes) then
            exit(false);
        // Si la ubicación se puede usar se mira una vez por ubicación en todo el proceso.
        clave := "Cod. Almacen" + '|' + "Cod. Bin";
        if prm_Utilizables.Get(clave, utilizable) then
            exit(utilizable);
        rUbicacionSGA.SetLoadFields(Bloqueada, "Cod. Zona SGA");
        if rUbicacionSGA.Get("Cod. Almacen", "Cod. Bin") then
            utilizable := rUbicacionSGA.EsUtilizable();
        prm_Utilizables.Add(clave, utilizable);
    end;
}
