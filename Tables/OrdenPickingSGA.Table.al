namespace AntonioNadal.SGA;

using Microsoft.Inventory.Location;
using System.Security.AccessControl;
using System.Security.User;

/// <summary>
/// Table Orden Picking SGA (ID 51108).
/// Cabecera de una orden de trabajo de almacén: qué documento hay que preparar, quién lo
/// prepara y en qué estado va.
///
/// La orden no mueve stock por sí misma. Quien mueve es Cod. "Gestion Contenido SGA" cuando
/// el preparador confirma cada línea, de modo que la orden es solo el guion del recorrido.
/// </summary>
table 51108 "Orden Picking SGA"
{
    Caption = 'Orden de picking SGA';
    DataClassification = ToBeClassified;
    LookupPageId = "Ordenes Picking SGA";
    DrillDownPageId = "Ordenes Picking SGA";

    fields
    {
        field(10; "No. Orden"; Code[20])
        {
            Caption = 'Nº orden';
            DataClassification = ToBeClassified;
            NotBlank = true;
        }
        field(20; "Cod. Almacen"; Code[10])
        {
            Caption = 'Cód. almacén';
            DataClassification = ToBeClassified;
            TableRelation = Location;
        }
        field(30; "Origen"; Enum "Origen Mov. SGA")
        {
            Caption = 'Origen';
            DataClassification = ToBeClassified;
            ToolTip = 'Flujo del que procede la orden. Se traslada al diario de movimientos al confirmar.';
        }
        field(31; "No. Documento Origen"; Code[20])
        {
            Caption = 'Nº documento origen';
            DataClassification = ToBeClassified;
            ToolTip = 'Documento que hay que preparar, por ejemplo el pedido de venta.';
        }
        field(40; Estado; Enum "Estado Orden SGA")
        {
            Caption = 'Estado';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(50; "Cod. Usuario Asignado"; Code[50])
        {
            Caption = 'Asignada a';
            DataClassification = EndUserIdentifiableInformation;
            TableRelation = User."User Name";
            ValidateTableRelation = false;
            ToolTip = 'Preparador que tiene asignada la orden.';

            trigger OnValidate()
            var
                cUserSelection: Codeunit "User Selection";
            begin
                cUserSelection.ValidateUserName("Cod. Usuario Asignado");
                ValidarAsignacion();
            end;
        }
        field(51; Prioridad; Integer)
        {
            Caption = 'Prioridad';
            DataClassification = ToBeClassified;
            MinValue = 0;
            ToolTip = 'Prioridad del pedido: cuanto mayor, antes sale con "Siguiente orden". A igual prioridad, por nº de pedido; dentro del pedido, palés, luego cajas (las de más volumen antes) y luego sueltos.';

            trigger OnValidate()
            var
                cPicking: Codeunit "Gestion Picking SGA";
            begin
                cPicking.ComprobarResponsablePicking();
            end;
        }
        field(60; Descripcion; Text[100])
        {
            Caption = 'Descripción';
            DataClassification = ToBeClassified;
        }
        field(61; "Nombre Cliente"; Text[100])
        {
            Caption = 'Cliente';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Cliente del pedido de venta, copiado al crear la orden.';
        }
        field(62; "Fecha Envio"; Date)
        {
            Caption = 'Fecha envío';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Fecha de envío del pedido de venta, copiada al crear la orden. Sirve para decidir qué preparar antes.';
        }
        field(63; Playa; Code[10])
        {
            Caption = 'Playa';
            DataClassification = ToBeClassified;
            Editable = false;
            TableRelation = "Zona SGA".Code where("Cod. Almacen" = field("Cod. Almacen"),
                                                  Playa = const(true));
            ToolTip = 'Playa donde se deja lo preparado. Nace con la playa por defecto de la configuración y se cambia con Cambiar playa mientras la orden no se ha empezado. La PDA la indica en cada línea y al terminar.';
        }
        field(64; "Descripcion Playa"; Text[50])
        {
            Caption = 'Descripción playa';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup("Zona SGA".Descripcion where("Cod. Almacen" = field("Cod. Almacen"),
                                                              Code = field(Playa)));
            ToolTip = 'Descripción de la playa de la orden.';
        }
        field(71; "Fecha Finalizacion"; DateTime)
        {
            Caption = 'Fecha finalización';
            DataClassification = ToBeClassified;
            Editable = false;
        }
        field(80; "Cod. Usuario Creacion"; Code[50])
        {
            Caption = 'Creada por';
            ToolTip = 'Usuario que creó la orden.';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = lookup(User."User Name" where("User Security ID" = field(SystemCreatedBy)));
        }
        field(90; "Fecha Paso a Documento"; DateTime)
        {
            Caption = 'Pasada al pedido';
            DataClassification = ToBeClassified;
            Editable = false;
            ToolTip = 'Última vez que lo recogido se pasó al pedido de venta (cantidad a enviar y lotes). En blanco si todavía no se ha pasado.';
        }
        field(100; "No. Lineas"; Integer)
        {
            Caption = 'Nº líneas';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = count("Linea Orden Picking SGA" where("No. Orden" = field("No. Orden")));
        }
        field(101; "Lineas Pendientes"; Integer)
        {
            Caption = 'Líneas pendientes';
            Editable = false;
            FieldClass = FlowField;
            // El mismo filtro que "Linea Orden Picking SGA".FiltrarPendientes: una CalcFormula
            // no puede llamar a un procedimiento.
            CalcFormula = count("Linea Orden Picking SGA" where("No. Orden" = field("No. Orden"),
                                                                Estado = filter(Pendiente | Parcial)));
        }
        field(102; "Cantidad Pendiente"; Decimal)
        {
            Caption = 'Unidades pendientes';
            Editable = false;
            FieldClass = FlowField;
            DecimalPlaces = 0 : 5;
            CalcFormula = sum("Linea Orden Picking SGA"."Cantidad Pendiente" where("No. Orden" = field("No. Orden")));
            ToolTip = 'Suma de lo que queda por recoger, en unidades base. Da idea del trabajo que queda en la orden.';
        }
        field(103; "Paradas Retenidas"; Integer)
        {
            Caption = 'Líneas retenidas';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = count("Linea Orden Picking SGA" where("No. Orden" = field("No. Orden"),
                                                                Retenida = const(true),
                                                                Estado = filter(Pendiente | Parcial)));
            ToolTip = 'Líneas que el preparador ha saltado dos veces y esperan al jefe de almacén. Mientras haya alguna, la orden no se termina.';
        }
    }

    keys
    {
        key(PK; "No. Orden")
        {
            Clustered = true;
        }
        key(Estado; "Cod. Almacen", Estado)
        {
        }
        key(Asignada; "Cod. Usuario Asignado", Estado)
        {
        }
        key(Asignacion; Estado, Prioridad, "No. Orden")
        {
        }
        key(Documento; "No. Documento Origen")
        {
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "No. Orden", "No. Documento Origen", Estado)
        {
        }
        fieldgroup(Brick; "No. Orden", "No. Documento Origen", Estado, "Lineas Pendientes")
        {
        }
    }

    trigger OnDelete()
    var
        rLinea: Record "Linea Orden Picking SGA";
        OrdenConRecogidasErr: Label 'No se puede eliminar la orden %1 porque ya tiene líneas recogidas. Cancélela en su lugar.', Comment = '%1 = nº orden';
    begin
        if TieneRecogido() then
            Error(OrdenConRecogidasErr, "No. Orden");

        rLinea.SetRange("No. Orden", "No. Orden");
        rLinea.DeleteAll(true);
    end;

    /// <summary>
    /// Recalcula el estado a partir de sus líneas. No hace Modify: decide el llamante.
    /// </summary>
    procedure RecalcularEstado()
    var
        rLinea: Record "Linea Orden Picking SGA";
        hayPendientes: Boolean;
        hayRecogidas: Boolean;
    begin
        if Estado = Estado::Cancelada then
            exit;

        rLinea.SetRange("No. Orden", "No. Orden");
        rLinea.FiltrarNoCanceladas();
        if rLinea.IsEmpty() then begin
            // Sin paradas, la orden aún se está creando. Con todas canceladas (Sin stock sin
            // alternativa), ya no queda nada que hacer: terminada si algo se llegó a recoger,
            // para que pase al pedido; si no, cancelada. Así no bloquea volver a enviar el pedido.
            rLinea.SetRange(Estado);
            if rLinea.IsEmpty() then
                Estado := EstadoSinEmpezar()
            else
                if not TieneRecogido() then
                    Estado := Estado::Cancelada
                else begin
                    Estado := Estado::Finalizada;
                    if "Fecha Finalizacion" = 0DT then
                        "Fecha Finalizacion" := CurrentDateTime();
                end;
            exit;
        end;

        rLinea.FiltrarPendientes();
        hayPendientes := not rLinea.IsEmpty();

        // Empezada: alguna parada lleva algo recogido, entera o a medias. Solo cuenta si quedan
        // pendientes: sin ellas está finalizada.
        if hayPendientes then
            hayRecogidas := TieneRecogido();

        case true of
            not hayPendientes:
                begin
                    Estado := Estado::Finalizada;
                    if "Fecha Finalizacion" = 0DT then
                        "Fecha Finalizacion" := CurrentDateTime();
                end;
            hayRecogidas:
                Estado := Estado::"En Proceso";
            else
                Estado := EstadoSinEmpezar();
        end;
    end;

    /// <summary>
    /// Avance del recorrido: paradas ya recogidas de las que cuentan, que son todas menos las
    /// canceladas. Solo usa "No. Orden", así que sirve sin leer la orden.
    /// </summary>
    procedure Progreso(var prm_Hechas: Integer; var prm_Total: Integer)
    var
        rLinea: Record "Linea Orden Picking SGA";
    begin
        rLinea.SetRange("No. Orden", "No. Orden");
        rLinea.FiltrarNoCanceladas();
        prm_Total := rLinea.Count();

        rLinea.SetRange(Estado, rLinea.Estado::Recogida);
        prm_Hechas := rLinea.Count();
    end;

    /// <summary>
    /// Indica si a la orden le quedan paradas para el preparador: pendientes y no retenidas.
    /// </summary>
    procedure TieneParadasParaPreparar(): Boolean
    var
        rLinea: Record "Linea Orden Picking SGA";
    begin
        rLinea.SetRange("No. Orden", "No. Orden");
        rLinea.FiltrarParaPreparar();
        exit(not rLinea.IsEmpty());
    end;

    /// <summary>
    /// Estado de una orden que todavía no se ha empezado a recoger: pendiente de asignar si la
    /// configuración exige asignación y nadie la tiene; abierta en cualquier otro caso.
    /// </summary>
    procedure EstadoSinEmpezar(): Enum "Estado Orden SGA"
    var
        rConfig: Record "Config. SGA";
    begin
        rConfig.ObtenerConfig();
        exit(EstadoSinEmpezar(rConfig."Exigir Asignacion Picking"));
    end;

    /// <summary>
    /// EstadoSinEmpezar con "Exigir Asignacion Picking" de la configuración ya leída.
    /// </summary>
    procedure EstadoSinEmpezar(prm_ExigirAsignacion: Boolean): Enum "Estado Orden SGA"
    begin
        if prm_ExigirAsignacion and ("Cod. Usuario Asignado" = '') then
            exit(Estado::"Pendiente Asignar");

        exit(Estado::Abierta);
    end;

    /// <summary>
    /// Indica si la orden sigue viva: pendiente de asignar, abierta o en proceso.
    /// </summary>
    procedure EstaViva(): Boolean
    begin
        exit(Estado in [Estado::"Pendiente Asignar", Estado::Abierta, Estado::"En Proceso"]);
    end;

    /// <summary>
    /// Deja solo las órdenes sin empezar: pendientes de asignar o abiertas.
    /// </summary>
    procedure FiltrarSinEmpezar()
    begin
        SetFilter(Estado, '%1|%2', Estado::"Pendiente Asignar", Estado::Abierta);
    end;

    /// <summary>
    /// Si alguna parada de la orden tiene algo recogido.
    /// </summary>
    procedure TieneRecogido(): Boolean
    var
        rLinea: Record "Linea Orden Picking SGA";
    begin
        rLinea.SetRange("No. Orden", "No. Orden");
        rLinea.SetFilter("Cantidad Recogida", '>%1', 0);
        exit(not rLinea.IsEmpty());
    end;

    /// <summary>
    /// Deja solo las órdenes vivas (las de EstaViva).
    /// </summary>
    procedure FiltrarVivas()
    begin
        SetFilter(Estado, '%1|%2|%3', Estado::"Pendiente Asignar", Estado::Abierta, Estado::"En Proceso");
    end;

    /// <summary>
    /// Deja solo las órdenes de venta de un pedido.
    /// </summary>
    procedure FiltrarPedido(prm_NoPedido: Code[20])
    begin
        SetCurrentKey("No. Documento Origen");
        SetRange("No. Documento Origen", prm_NoPedido);
        SetRange(Origen, Origen::Venta);
    end;

    /// <summary>
    /// Al cambiar el preparador, una orden sin empezar pasa de pendiente de asignar a abierta
    /// o al revés. Una orden ya empezada se puede reasignar, pero no dejar sin nadie si la
    /// configuración exige asignación: quedaría a medias sin que nadie la vea.
    /// </summary>
    local procedure ValidarAsignacion()
    var
        rConfig: Record "Config. SGA";
        cPicking: Codeunit "Gestion Picking SGA";
        OrdenNoAsignableErr: Label 'La orden %1 está %2 y ya no se puede asignar.', Comment = '%1 = nº orden, %2 = estado';
        OrdenEmpezadaSinAsignarErr: Label 'La orden %1 ya está empezada. Reasígnela a otro preparador en lugar de dejarla sin asignar.', Comment = '%1 = nº orden';
    begin
        cPicking.ComprobarResponsablePicking();

        if not EstaViva() then
            Error(OrdenNoAsignableErr, "No. Orden", Estado);

        if Estado = Estado::"En Proceso" then begin
            rConfig.ObtenerConfig();
            if rConfig."Exigir Asignacion Picking" and ("Cod. Usuario Asignado" = '') then
                Error(OrdenEmpezadaSinAsignarErr, "No. Orden");
            exit;
        end;

        Estado := EstadoSinEmpezar();
    end;

    /// <summary>
    /// Estilo de la fecha de envío: en rojo si ya ha llegado o ha pasado.
    /// </summary>
    procedure EstiloFechaEnvio(): Text
    begin
        if ("Fecha Envio" <> 0D) and ("Fecha Envio" <= WorkDate()) then
            exit('Unfavorable');

        exit('Standard');
    end;

    /// <summary>
    /// Expresión de estilo para las páginas.
    /// </summary>
    procedure EstiloEstado(): Text
    begin
        case Estado of
            Estado::"Pendiente Asignar":
                exit('Attention');
            Estado::Abierta:
                exit('Standard');
            Estado::"En Proceso":
                exit('Ambiguous');
            Estado::Finalizada:
                exit('Favorable');
            Estado::Cancelada:
                exit('Subordinate');
        end;

        exit('Standard');
    end;
}
