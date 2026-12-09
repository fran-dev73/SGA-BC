namespace AntonioNadal.SGA;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;

/// <summary>
/// Table Buffer Conciliacion SGA (ID 51107).
/// Resultado de la última conciliación entre el stock de BC (movs. de producto) y el
/// contenido por ubicación de SGA, por producto, almacén y lote.
///
/// No es temporal a propósito: el informe la rellena y la página "Conciliacion SGA" la
/// consulta después. Las filas se guardan por usuario, así que dos personas pueden
/// conciliar a la vez sin pisarse.
///
/// Es también la tabla de stock por lote en memoria: "Pendiente Ubicar SGA" y la carga inicial
/// la usan como temporal, y para eso llevan los campos 90 a 96 (caducidad, lo que está en
/// documentos, lo que se ubica desde la página, su desglose y, en Pendiente de ubicar, el
/// origen y su documento), que la conciliación no rellena. La simulación del paso a lotes
/// (Cod. "Paso a Lotes SGA") la usa igual, con los campos 97 y 98 (situación y si no se puede
/// pasar).
/// </summary>
table 51107 "Buffer Conciliacion SGA"
{
    Caption = 'Conciliación SGA vs stock';
    DataClassification = ToBeClassified;

    fields
    {
        field(5; "Cod. Usuario"; Code[50])
        {
            Caption = 'Cód. usuario';
            DataClassification = EndUserIdentifiableInformation;
        }
        field(10; "No. Producto"; Code[20])
        {
            Caption = 'Nº producto';
            DataClassification = ToBeClassified;
            TableRelation = Item;
        }
        field(30; "Cod. Almacen"; Code[10])
        {
            Caption = 'Cód. almacén';
            DataClassification = ToBeClassified;
            TableRelation = Location;
        }
        field(40; "No. Lote"; Code[50])
        {
            Caption = 'Nº lote';
            DataClassification = ToBeClassified;
        }
        field(50; "Stock BC"; Decimal)
        {
            Caption = 'Stock BC';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            ToolTip = 'Existencias según los movimientos de producto, en unidad de medida base.';
        }
        field(51; "Stock SGA"; Decimal)
        {
            Caption = 'Stock SGA';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            ToolTip = 'Suma del contenido de todas las ubicaciones, en unidad de medida base.';
        }
        field(52; Diferencia; Decimal)
        {
            Caption = 'Diferencia';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            ToolTip = 'Stock BC menos stock SGA. Positivo: hay stock sin ubicar. Negativo: sobra en ubicaciones.';
        }
        field(70; "Unidad Medida Base"; Code[10])
        {
            Caption = 'Unidad medida base';
            DataClassification = ToBeClassified;
            ToolTip = 'Unidad de medida base del producto, la de todas las cantidades de la línea.';
        }
        field(80; Descripcion; Text[100])
        {
            Caption = 'Descripción';
            ToolTip = 'Descripción del producto.';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup(Item.Description where("No." = field("No. Producto")));
        }
        field(90; "Fecha Caducidad"; Date)
        {
            Caption = 'Fecha caducidad';
            DataClassification = ToBeClassified;
            ToolTip = 'Caducidad del lote, la del stock de BC.';
        }
        field(91; "En Documentos"; Decimal)
        {
            Caption = 'En recepciones o ensamblados';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            ToolTip = 'Parte de lo sin ubicar que está pendiente en "Ubicar recepciones" o "Ubicar ensamblados". Se ubica desde esas pantallas: si se ubicara por otro lado, ellas lo volverían a pedir.';
        }
        field(92; "A Ubicar"; Decimal)
        {
            Caption = 'A ubicar aquí';
            DataClassification = ToBeClassified;
            DecimalPlaces = 0 : 5;
            ToolTip = 'Lo sin ubicar que no tiene documento pendiente: es lo que se ubica desde esta página.';
        }
        field(93; Desglose; Text[100])
        {
            Caption = 'Desglose';
            DataClassification = ToBeClassified;
            ToolTip = 'Lo que hay que ubicar aquí, en palés, cajas y botellas sueltas.';
        }
        field(95; Origen; Enum "Origen Pendiente SGA")
        {
            Caption = 'Origen';
            DataClassification = ToBeClassified;
            ToolTip = 'Qué metió en BC el stock sin ubicar: Compra (albarán de compra), Ensamblado, Producción, Ajuste (ajuste positivo en un diario de productos o en el inventario físico), Traspaso (entrada de un pedido de transferencia), Devolución de venta (abono o recepción de devolución de un cliente), Devolución de consumo (material que vuelve al almacén desde un ensamblado o una orden de producción). Quitado en SGA: se sacó de su ubicación (vaciar, quitar, recuento a la baja).';
        }
        field(96; "Documento Origen"; Code[20])
        {
            Caption = 'Documento';
            DataClassification = ToBeClassified;
            ToolTip = 'Nº del documento de BC con el que entró el stock: el albarán de compra, el ensamblado, el diario… En blanco si se quitó en SGA.';
        }
        field(97; Situacion; Text[250])
        {
            Caption = 'Situación';
            DataClassification = ToBeClassified;
            ToolTip = 'En la simulación del paso a lotes: qué pasaría con el producto en ese almacén (cuadra, diferencia entre BC y SGA, lo que impide pasarlo) o, en una línea de lote, que ese lote se crearía en BC.';
        }
        field(98; "No Se Puede Pasar"; Boolean)
        {
            Caption = 'No se puede pasar';
            DataClassification = ToBeClassified;
            ToolTip = 'En la simulación del paso a lotes: el producto no se puede pasar a lotes ahora; la situación dice por qué.';
        }
    }

    keys
    {
        key(PK; "Cod. Usuario", "No. Producto", "Cod. Almacen", "No. Lote")
        {
            Clustered = true;
        }
        key(Diferencia; "Cod. Usuario", Diferencia)
        {
        }
    }

    /// <summary>
    /// Calcula la diferencia: positiva, stock sin ubicar; negativa, sobra en ubicaciones.
    /// </summary>
    procedure CalcularDiferencia()
    begin
        Diferencia := Round("Stock BC" - "Stock SGA", 0.00001);
    end;

    /// <summary>
    /// Deja solo las filas del usuario actual. No quita otros filtros ni cambia de grupo de
    /// filtros, para que una página pueda llamarlo dentro de su FilterGroup.
    /// </summary>
    procedure FiltrarUsuarioActual()
    var
        rConfig: Record "Config. SGA";
    begin
        SetRange("Cod. Usuario", rConfig.UsuarioActual());
    end;

    /// <summary>
    /// Expresión de estilo para la página de conciliación, según el signo de la diferencia.
    /// </summary>
    procedure EstiloConciliacion(): Text
    begin
        case true of
            Diferencia = 0:
                exit('Favorable');
            Diferencia > 0:
                exit('Ambiguous');
            else
                exit('Unfavorable');
        end;
    end;
}
