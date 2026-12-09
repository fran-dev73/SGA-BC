namespace AntonioNadal.SGA;

/// <summary>
/// Page Cue SGA (ID 51111).
/// Indicadores del rol center de almacén: cuántas ubicaciones hay y en qué estado,
/// cuánto contenido está bloqueado o reservado, cómo va el picking y cuántos movimientos ha
/// habido hoy.
/// </summary>
page 51111 "Cue SGA"
{
    Caption = 'Almacén SGA';
    PageType = CardPart;
    SourceTable = "Cue SGA";
    ApplicationArea = All;
    RefreshOnActivate = true;

    layout
    {
        area(Content)
        {
            cuegroup(Picking)
            {
                Caption = 'Picking';

                field("Ordenes Sin Asignar"; Rec."Ordenes Sin Asignar")
                {
                    ToolTip = 'Órdenes de picking que esperan a que el responsable las asigne a un preparador.';
                    ApplicationArea = All;
                    DrillDownPageId = "Asignar Ordenes Picking SGA";
                    Style = Attention;
                }
                field("Ordenes Sin Empezar"; Rec."Ordenes Sin Empezar")
                {
                    ToolTip = 'Órdenes de picking abiertas que nadie ha empezado a recoger.';
                    ApplicationArea = All;
                }
                field("Ordenes En Proceso"; Rec."Ordenes En Proceso")
                {
                    ToolTip = 'Órdenes de picking que se están recogiendo.';
                    ApplicationArea = All;
                }
                field("Ordenes Envio Vencido"; Rec."Ordenes Envio Vencido")
                {
                    ToolTip = 'Órdenes de picking sin terminar cuyo pedido tiene la fecha de envío hoy o antes.';
                    ApplicationArea = All;
                    Style = Unfavorable;
                }
                field("Paradas Retenidas"; Rec."Paradas Retenidas")
                {
                    ToolTip = 'Líneas de picking que el preparador ha saltado dos veces y esperan a que el jefe de almacén las resuelva.';
                    ApplicationArea = All;
                    DrillDownPageId = "Lineas Picking SGA";
                    Style = Unfavorable;
                }
                field("Ordenes Sin Pasar Pedido"; Rec."Ordenes Sin Pasar Pedido")
                {
                    ToolTip = 'Órdenes de venta terminadas cuyo resultado no se ha pasado al pedido. Hay que pasarlas a mano con Pasar al pedido.';
                    ApplicationArea = All;
                    Style = Unfavorable;
                }
                field("Reubicaciones Pendientes"; Rec."Reubicaciones Pendientes")
                {
                    ToolTip = 'Movimientos de almacenamiento a picking que quedan por hacer.';
                    ApplicationArea = All;
                    DrillDownPageId = "Reposiciones SGA";
                }
                field("Picking Vacios"; Rec."Picking Vacios")
                {
                    ToolTip = 'Huecos de picking vacíos: si tienen reposición en camino, si se rellenarán solos o por qué no.';
                    ApplicationArea = All;
                    DrillDownPageId = "Huecos Picking Vacios SGA";
                    Style = Ambiguous;
                }
                field("Ordenes Terminadas Hoy"; Rec."Ordenes Terminadas Hoy")
                {
                    ToolTip = 'Órdenes de picking terminadas en la fecha de trabajo.';
                    ApplicationArea = All;
                    Style = Favorable;
                }
                field("Desvios Hoy"; Rec."Desvios Hoy")
                {
                    ToolTip = 'Líneas confirmadas hoy en una ubicación distinta de la propuesta.';
                    ApplicationArea = All;
                    DrillDownPageId = "Lineas Picking SGA";
                    Style = Ambiguous;
                }
            }
            cuegroup(Ubicaciones)
            {
                Caption = 'Ubicaciones';

                field("Ubicaciones Totales"; Rec."Ubicaciones Totales")
                {
                    ToolTip = 'Total de ubicaciones dadas de alta en SGA.';
                    ApplicationArea = All;
                }
                field("Ubicaciones Vacias"; Rec."Ubicaciones Vacias")
                {
                    ToolTip = 'Ubicaciones sin nada dentro, disponibles para ubicar.';
                    ApplicationArea = All;
                    Style = Favorable;
                }
                field("Ubicaciones Parciales"; Rec."Ubicaciones Parciales")
                {
                    ToolTip = 'Ubicaciones con contenido y hueco todavía disponible.';
                    ApplicationArea = All;
                }
                field("Ubicaciones Llenas"; Rec."Ubicaciones Llenas")
                {
                    ToolTip = 'Ubicaciones que han alcanzado su capacidad declarada.';
                    ApplicationArea = All;
                    Style = Ambiguous;
                }
                field("Ubicaciones Bloqueadas"; Rec."Ubicaciones Bloqueadas")
                {
                    ToolTip = 'Ubicaciones bloqueadas, que no admiten entradas ni se proponen para recoger.';
                    ApplicationArea = All;
                    Style = Unfavorable;
                }
            }
            cuegroup(Contenido)
            {
                Caption = 'Contenido';

                field("Lineas Contenido"; Rec."Lineas Contenido")
                {
                    ToolTip = 'Combinaciones producto-lote-ubicación que hay en el almacén.';
                    ApplicationArea = All;
                }
                field("Contenido Reservado"; Rec."Contenido Reservado")
                {
                    ToolTip = 'Líneas de contenido con cantidad comprometida por órdenes de picking.';
                    ApplicationArea = All;
                }
                field("Contenido Caducidad Proxima"; Rec."Contenido Caducidad Proxima")
                {
                    ToolTip = 'Líneas de contenido ya caducadas (en rojo, no se cogen) o que caducan dentro de los días de aviso de la configuración SGA.';
                    ApplicationArea = All;
                    DrillDownPageId = "Contenido Ubicaciones SGA";
                    Style = Unfavorable;
                }
                field("Contenido Bloqueado"; Rec."Contenido Bloqueado")
                {
                    ToolTip = 'Líneas de contenido bloqueadas, que el motor de picking no propone.';
                    ApplicationArea = All;
                    Style = Unfavorable;
                }
            }

            cuegroup(Actividad)
            {
                Caption = 'Actividad de hoy';

                field("Movimientos Periodo"; Rec."Movimientos Periodo")
                {
                    Caption = 'Movimientos de hoy';
                    ToolTip = 'Movimientos de ubicación registrados en la fecha de trabajo.';
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        rConfig: Record "Config. SGA";
    begin
        Rec.ObtenerCue(rConfig);
    end;
}
