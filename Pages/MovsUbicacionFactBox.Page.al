namespace AntonioNadal.SGA;

/// <summary>
/// Page Movs. Ubicacion FactBox (ID 51110).
/// Factbox con los últimos movimientos de ubicación, del más reciente al más antiguo.
/// Se filtra con el SubPageLink de la página que lo contiene o, para una ubicación (entradas
/// y salidas), con MostrarUbicacion.
/// </summary>
page 51110 "Movs. Ubicacion FactBox"
{
    Caption = 'Últimos movimientos SGA';
    PageType = ListPart;
    SourceTable = "Movimiento Ubicacion SGA";
    ApplicationArea = All;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    SourceTableView = sorting("No. Movimiento") order(descending);

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(FechaHoraRegistro; Rec.SystemCreatedAt)
                {
                    Caption = 'Fecha-hora registro';
                    ToolTip = 'Momento exacto en que se registró el movimiento.';
                    ApplicationArea = All;
                }
                field("Tipo Movimiento"; Rec."Tipo Movimiento")
                {
                    ToolTip = 'Naturaleza del movimiento.';
                    ApplicationArea = All;
                }
                field(Recorrido; RecorridoTexto)
                {
                    Caption = 'Recorrido';
                    ToolTip = 'Ubicación de origen y de destino del movimiento.';
                    ApplicationArea = All;
                }
                field("No. Producto"; Rec."No. Producto")
                {
                    ToolTip = 'Producto movido.';
                    ApplicationArea = All;
                }
                field("No. Lote"; Rec."No. Lote")
                {
                    ToolTip = 'Lote movido.';
                    ApplicationArea = All;
                }
                field("Cantidad Base"; Rec."Cantidad Base")
                {
                    ToolTip = 'Cantidad aplicada al contenido, en unidades base.';
                    ApplicationArea = All;
                }
                field("Cod. Usuario"; Rec."Cod. Usuario")
                {
                    ToolTip = 'Usuario que registró el movimiento.';
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(VerTodos)
            {
                Caption = 'Ver todos';
                ToolTip = 'Abre el diario de movimientos de ubicación con el mismo filtro que el FactBox.';
                ApplicationArea = All;
                Image = Entries;

                trigger OnAction()
                var
                    rMovimiento: Record "Movimiento Ubicacion SGA";
                begin
                    if PorUbicacion then
                        rMovimiento.FiltrarUbicacion(AlmacenFiltro, UbicacionFiltro)
                    else begin
                        // Los filtros del enlace con la página que contiene el FactBox van en el grupo 4.
                        Rec.FilterGroup(4);
                        rMovimiento.CopyFilters(Rec);
                        Rec.FilterGroup(0);
                    end;
                    Page.Run(Page::"Movs. Ubicacion SGA", rMovimiento);
                end;
            }
        }
    }

    var
        RecorridoTexto: Text;
        AlmacenFiltro: Code[10];
        UbicacionFiltro: Code[20];
        PorUbicacion: Boolean;

    trigger OnAfterGetRecord()
    begin
        RecorridoTexto := Rec.Recorrido();
    end;

    /// <summary>
    /// Enseña los movimientos de entrada y de salida de una ubicación. La página que contiene
    /// el FactBox lo llama al cambiar de registro, en lugar de enlazarlo con SubPageLink.
    /// </summary>
    procedure MostrarUbicacion(prm_Almacen: Code[10]; prm_Ubicacion: Code[20])
    begin
        PorUbicacion := true;
        AlmacenFiltro := prm_Almacen;
        UbicacionFiltro := prm_Ubicacion;
        Rec.FiltrarUbicacion(prm_Almacen, prm_Ubicacion);
        CurrPage.Update(false);
    end;
}
