namespace AntonioNadal.SGA;

using Microsoft.Foundation.UOM;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;

/// <summary>
/// Table Linea Orden Picking SGA (ID 51109).
/// Cada línea es una parada del recorrido: ir a una ubicación concreta y recoger una
/// cantidad de un producto y lote determinados.
///
/// Una línea del documento origen puede dar varias líneas de picking si la cantidad está
/// distribuida entre varias ubicaciones o varios lotes, por eso se guarda "No. Linea Origen".
/// En una reubicación (orden de origen Reposicion) la parada lleva además "Cod. Bin Destino":
/// lo recogido no sale del almacén, se deja en esa ubicación de picking.
/// Las líneas se ordenan por "Secuencia Picking" para que el recorrido sea el físico.
/// </summary>
table 51109 "Linea Orden Picking SGA"
{
    Caption = 'Línea de picking SGA';
    DataClassification = ToBeClassified;

    fields
    {
        field(10; "No. Orden"; Code[20])
        {
            Caption = 'Nº orden';
            DataClassification = ToBeClassified;
            TableRelation = "Orden Picking SGA"."No. Orden";
        }
        field(11; "No. Linea"; Integer)
        {
            Caption = 'Nº línea';
            DataClassification = ToBeClassified;
        }
        field(20; "Cod. Almacen"; Code[10])
        {
            Caption = 'Cód. almacén';
            DataClassification = ToBeClassified;
            TableRelation = Location;
        }
        field(30; "No. Producto"; Code[20])
        {
            Caption = 'Nº producto';
            DataClassification = ToBeClassified;
            TableRelation = Item;
        }
        field(31; "Descripcion Producto"; Text[100])
        {
            Caption = 'Descripción';
            DataClassification = ToBeClassified;
        }
        field(33; "No. Lote"; Code[50])
        {
            Caption = 'Nº lote';
            DataClassification = ToBeClassified;
        }
        field(34; "Fecha Caducidad"; Date)
        {
            Caption = 'Fecha caducidad';
            DataClassification = ToBeClassified;
        }
        field(36; SSCC; Code[20])
        {
            Caption = 'SSCC';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Palé (SSCC) del que se recoge en la ubicación propuesta.';
        }
        field(37; "SSCC Recogido"; Code[20])
        {
            Caption = 'SSCC recogido';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Palé (SSCC) del que se ha recogido de verdad. Es otro si el preparador ha cogido de otra ubicación o de otro palé.';
        }
        field(35; "No. Documento Origen"; Code[20])
        {
            Caption = 'Nº documento origen';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Pedido de venta del que sale la línea. Es el mismo de la cabecera de la orden; se repite aquí para poder sumar lo preparado por línea de pedido.';
        }
        field(40; "Cod. Unidad Medida"; Code[10])
        {
            Caption = 'Unidad de medida';
            DataClassification = ToBeClassified;
        }
        field(41; "UM Documento"; Code[10])
        {
            Caption = 'UM pedido';
            DataClassification = ToBeClassified;
            ToolTip = 'Unidad de medida de la línea del pedido. Es la que ve el preparador: las cantidades de la línea se guardan en UM base.';
        }
        field(42; "Ctdad. por UM Documento"; Decimal)
        {
            Caption = 'Ctdad. por UM pedido';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            InitValue = 1;
        }
        field(50; "Cantidad a Recoger"; Decimal)
        {
            Caption = 'Cantidad a recoger';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            MinValue = 0;
        }
        field(51; "Cantidad Recogida"; Decimal)
        {
            Caption = 'Cantidad recogida';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            MinValue = 0;
            Editable = false;
        }
        field(52; "Cantidad Pendiente"; Decimal)
        {
            Caption = 'Cantidad pendiente';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            Editable = false;
        }
        field(53; "Cantidad Recogida UM Pedido"; Decimal)
        {
            Caption = 'Cantidad recogida (UM pedido)';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            Editable = false;
            ToolTip = 'Lo recogido en la unidad de medida de la línea del pedido. Es lo que suma la cantidad preparada de la línea de venta.';
        }
        field(60; "Cod. Bin Propuesto"; Code[20])
        {
            Caption = 'Ubicación propuesta';
            DataClassification = ToBeClassified;
            TableRelation = "Ubicacion SGA"."Cod. Bin" where("Cod. Almacen" = field("Cod. Almacen"));
            ToolTip = 'Ubicación de la que el sistema dice que hay que recoger.';
        }
        field(61; "Cod. Bin Confirmado"; Code[20])
        {
            Caption = 'Ubicación confirmada';
            DataClassification = ToBeClassified;
            TableRelation = "Ubicacion SGA"."Cod. Bin" where("Cod. Almacen" = field("Cod. Almacen"));
            ToolTip = 'Ubicación de la que el preparador ha recogido realmente.';
        }
        field(62; "Cod. Bin Destino"; Code[20])
        {
            Caption = 'Ubicación destino';
            DataClassification = ToBeClassified;
            TableRelation = "Ubicacion SGA"."Cod. Bin" where("Cod. Almacen" = field("Cod. Almacen"));
            Editable = false;
            ToolTip = 'En una reposición, ubicación de picking en la que se deja lo recogido. En blanco en el picking de un pedido.';
        }
        field(70; Estado; Enum "Estado Linea Picking SGA")
        {
            Caption = 'Estado';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(80; "Secuencia Picking"; Integer)
        {
            Caption = 'Secuencia picking';
            DataClassification = ToBeClassified;
            ToolTip = 'Orden de recorrido físico. Las líneas se recorren de menor a mayor.';
        }
        field(90; "No. Linea Origen"; Integer)
        {
            Caption = 'Nº línea origen';
            DataClassification = ToBeClassified;
            ToolTip = 'Línea del documento origen que ha generado esta línea.';
        }
        field(100; "Fecha Confirmacion"; DateTime)
        {
            Caption = 'Fecha confirmación';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(101; "Cod. Usuario Confirmacion"; Code[50])
        {
            Caption = 'Confirmada por';
            DataClassification = EndUserIdentifiableInformation;
            Editable = false;
        }
        field(110; "Veces Saltada"; Integer)
        {
            Caption = 'Veces saltada';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Cuántas veces el preparador ha pulsado Saltar en esta línea. A la segunda queda retenida.';
        }
        field(111; Retenida; Boolean)
        {
            Caption = 'Retenida';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'La línea se ha saltado dos veces: algo impide recogerla. El preparador ya no la ve y sigue pendiente hasta que el jefe de almacén la resuelva desde Líneas retenidas.';
        }
        field(112; "Fecha Retencion"; DateTime)
        {
            Caption = 'Fecha retención';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Momento en que la línea quedó retenida.';
        }
        field(113; "Retenida por"; Code[50])
        {
            Caption = 'Retenida por';
            DataClassification = EndUserIdentifiableInformation;
            Editable = false;
            ToolTip = 'Preparador que saltó la línea por segunda vez.';
        }
        field(114; Desvio; Boolean)
        {
            Caption = 'Desvío';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'La línea se ha recogido de una ubicación distinta de la propuesta. Se guarda al confirmarla para poder contar los desvíos.';
        }
    }

    keys
    {
        key(PK; "No. Orden", "No. Linea")
        {
            Clustered = true;
            SumIndexFields = "Cantidad Pendiente";
        }
        key(Recorrido; "No. Orden", Estado, "Secuencia Picking")
        {
        }
        // Recorrido del preparador: las saltadas quedan detrás de las que no, para el final.
        key(RecorridoPreparar; "No. Orden", "Veces Saltada", "Secuencia Picking")
        {
        }
        key(Producto; "No. Producto", "No. Lote")
        {
        }
        key(LineaPedido; "No. Documento Origen", "No. Linea Origen")
        {
            SumIndexFields = "Cantidad Recogida UM Pedido", "Cantidad Recogida";
        }
        // Reubicaciones pendientes hacia una ubicación (la propuesta no la da a otro producto).
        key(Destino; "Cod. Almacen", "Cod. Bin Destino", Estado)
        {
        }
        // Las retenidas pendientes del jefe de almacén (pila del rol center y lista).
        key(Retenidas; Retenida, "Cod. Almacen", Estado)
        {
        }
        // Desvíos de ubicación por día (pila del rol center).
        key(Desvios; Desvio, "Cod. Almacen", "Fecha Confirmacion")
        {
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "No. Producto", "Cod. Bin Propuesto", "Cantidad a Recoger")
        {
        }
    }

    trigger OnInsert()
    begin
        ActualizarPendiente();
    end;

    /// <summary>
    /// Recalcula cantidad pendiente y estado a partir de lo recogido.
    /// No hace Modify: decide el llamante.
    /// </summary>
    procedure ActualizarPendiente()
    begin
        "Cantidad Recogida UM Pedido" := EnUMDocumento("Cantidad Recogida");

        if Estado = Estado::Cancelada then begin
            "Cantidad Pendiente" := 0;
            exit;
        end;

        "Cantidad Pendiente" := "Cantidad a Recoger" - "Cantidad Recogida";
        if "Cantidad Pendiente" < 0 then
            "Cantidad Pendiente" := 0;

        case true of
            "Cantidad Recogida" <= 0:
                Estado := Estado::Pendiente;
            "Cantidad Pendiente" > 0:
                Estado := Estado::Parcial;
            else
                Estado := Estado::Recogida;
        end;
    end;

    /// <summary>
    /// Expresión de estilo para las páginas.
    /// </summary>
    procedure EstiloEstado(): Text
    begin
        if Retenida and (Estado in [Estado::Pendiente, Estado::Parcial]) then
            exit('Unfavorable');

        case Estado of
            Estado::Pendiente:
                exit('Standard');
            Estado::Parcial:
                exit('Ambiguous');
            Estado::Recogida:
                exit('Favorable');
            Estado::Cancelada:
                exit('Subordinate');
        end;

        exit('Standard');
    end;

    /// <summary>
    /// Pasa una cantidad en UM base a la UM del pedido, que es en la que habla el preparador.
    /// </summary>
    procedure EnUMDocumento(prm_CantidadBase: Decimal): Decimal
    var
        cUOMMgt: Codeunit "Unit of Measure Management";
    begin
        if "Ctdad. por UM Documento" <= 0 then
            exit(prm_CantidadBase);

        exit(cUOMMgt.CalcQtyFromBase(prm_CantidadBase, "Ctdad. por UM Documento"));
    end;

    /// <summary>
    /// Cantidad base que corresponde a lo que el preparador teclea en la UM del pedido. Si
    /// teclea lo pendiente (prm_PendienteDocumento, lo que se le enseña), se toma el pendiente
    /// exacto en base para no dejar restos de redondeo.
    /// </summary>
    procedure CantidadBaseDesdeDocumento(prm_Cantidad: Decimal; prm_PendienteDocumento: Decimal): Decimal
    var
        cUOMMgt: Codeunit "Unit of Measure Management";
    begin
        if prm_Cantidad = prm_PendienteDocumento then
            exit("Cantidad Pendiente");
        if "Ctdad. por UM Documento" <= 0 then
            exit(prm_Cantidad);
        exit(cUOMMgt.CalcBaseQty(prm_Cantidad, "Ctdad. por UM Documento"));
    end;

    /// <summary>
    /// Deja solo las paradas de una línea del pedido, de todas sus órdenes, por la clave con
    /// sumatorios de lo recogido. Solo las paradas de venta llevan el pedido como documento de
    /// origen.
    /// </summary>
    procedure FiltrarLineaPedido(prm_NoPedido: Code[20]; prm_NoLineaPedido: Integer)
    begin
        SetCurrentKey("No. Documento Origen", "No. Linea Origen");
        SetRange("No. Documento Origen", prm_NoPedido);
        SetRange("No. Linea Origen", prm_NoLineaPedido);
    end;

    /// <summary>
    /// Si hay una reposición sin terminar en el almacén hacia prm_Destino (en blanco, hacia
    /// cualquier ubicación): de prm_Producto o, con prm_DeOtroProducto, de cualquier otro.
    /// </summary>
    procedure HayReposicionPendiente(prm_Almacen: Code[10]; prm_Destino: Code[20]; prm_Producto: Code[20]; prm_DeOtroProducto: Boolean): Boolean
    var
        rLinea: Record "Linea Orden Picking SGA";
    begin
        rLinea.SetRange("Cod. Almacen", prm_Almacen);
        if prm_Destino <> '' then
            rLinea.SetRange("Cod. Bin Destino", prm_Destino)
        else
            rLinea.SetFilter("Cod. Bin Destino", '<>%1', '');
        if prm_DeOtroProducto then
            rLinea.SetFilter("No. Producto", '<>%1', prm_Producto)
        else
            rLinea.SetRange("No. Producto", prm_Producto);
        rLinea.FiltrarPendientes();
        exit(not rLinea.IsEmpty());
    end;

    /// <summary>
    /// Deja solo las paradas que quedan por recoger: pendientes o recogidas en parte. No toca
    /// la clave ni el resto de filtros, que pone cada llamante.
    /// </summary>
    procedure FiltrarPendientes()
    begin
        SetFilter(Estado, '%1|%2', Estado::Pendiente, Estado::Parcial);
    end;

    /// <summary>
    /// Deja solo las paradas no canceladas. No toca la clave ni el resto de filtros.
    /// </summary>
    procedure FiltrarNoCanceladas()
    begin
        SetFilter(Estado, '<>%1', Estado::Cancelada);
    end;

    /// <summary>
    /// Deja solo las paradas que le tocan al preparador: las pendientes que no están retenidas.
    /// Las retenidas siguen pendientes, pero las resuelve el jefe de almacén.
    /// </summary>
    procedure FiltrarParaPreparar()
    begin
        FiltrarPendientes();
        SetRange(Retenida, false);
    end;

    /// <summary>
    /// UM con la que se enseña la parada: la del pedido, o la base si la parada es anterior
    /// a que se guardara.
    /// </summary>
    procedure UMVisible(): Code[10]
    begin
        if "UM Documento" <> '' then
            exit("UM Documento");

        exit("Cod. Unidad Medida");
    end;

    /// <summary>
    /// Estilo de la ubicación confirmada: resaltada si el preparador se ha desviado.
    /// </summary>
    procedure EstiloUbicacionConfirmada(): Text
    begin
        if Desvio then
            exit('Attention');

        exit('Standard');
    end;
}
