namespace AntonioNadal.SGA;

using Microsoft.Inventory.Item;

/// <summary>
/// Page Huecos Picking Vacios SGA (ID 51116).
/// Los huecos de picking vacíos (Ubicacion SGA.FiltrarPickingVacias), en el orden del recorrido,
/// con lo que va a pasar con cada uno (Cod. "Reposiciones SGA".SituacionHueco): reposición en
/// camino, la que hará la próxima planificación o por qué no se rellena solo. Desde aquí se
/// planifica o se elige a mano el producto de un hueco (ReponerEnHueco).
/// </summary>
page 51116 "Huecos Picking Vacios SGA"
{
    Caption = 'Huecos de picking vacíos SGA';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "Ubicacion SGA";
    SourceTableView = sorting("Cod. Almacen", "Estado SGA", "Secuencia Picking")
                      where("Estado SGA" = const(Vacia), "Tipo Ubicacion" = const(Picking));
    CardPageId = "Ficha Ubicacion SGA";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Huecos)
            {
                field("Cod. Bin"; Rec."Cod. Bin")
                {
                    Caption = 'Cód. Ubicación';
                }
                field("Cod. Almacen"; Rec."Cod. Almacen")
                {
                    ToolTip = 'Almacén al que pertenece la ubicación.';
                    Visible = false;
                }
                field("Cod. Zona SGA"; Rec."Cod. Zona SGA")
                {
                    ToolTip = 'Zona a la que pertenece la ubicación.';
                }
                field("Producto Fijo"; Rec."Producto Fijo")
                {
                    ToolTip = 'Producto que tiene esta ubicación como casa. Solo se admite este producto.';
                }
                field(Producto; Producto)
                {
                    Caption = 'Producto a reponer';
                    ToolTip = 'Producto que va en camino o que traerá la próxima planificación. En blanco si el hueco no se rellena solo.';
                    TableRelation = Item;
                }
                field(Situacion; Situacion)
                {
                    Caption = 'Situación';
                    ToolTip = 'Si el hueco tiene una reposición en camino, si la próxima planificación lo repondrá y con qué criterio, o por qué no se rellena solo.';
                    StyleExpr = EstiloSituacion;
                }
                field("Fecha Ultimo Movimiento"; Rec."Fecha Ultimo Movimiento")
                {
                    ToolTip = 'Fecha y hora del último movimiento registrado en la ubicación.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Planificar)
            {
                Caption = 'Planificar reposiciones';
                ToolTip = 'Planifica ahora lo que haría el proceso periódico: rellena los huecos con su producto fijo o el último que tuvieron, y lleva a picking los productos que no están, los de más rotación primero.';
                Image = Planning;

                trigger OnAction()
                var
                    cReposiciones: Codeunit "Reposiciones SGA";
                    PlanificadasMsg: Label 'Se han planificado %1 reposiciones.', Comment = '%1 = número';
                begin
                    Message(PlanificadasMsg, cReposiciones.PlanificarAlmacen());
                    CurrPage.Update(false);
                end;
            }
            action(ReponerCon)
            {
                Caption = 'Reponer con';
                ToolTip = 'Elige el producto con el que se rellena este hueco y planifica su reposición desde almacenamiento: un palé como mucho.';
                Image = Item;

                trigger OnAction()
                var
                    rItem: Record Item;
                    cReposiciones: Codeunit "Reposiciones SGA";
                    PlanificadaMsg: Label 'Se ha planificado la reposición de %1 a la ubicación %2.', Comment = '%1 = producto, %2 = ubicación';
                begin
                    if Page.RunModal(Page::"Item List", rItem) <> Action::LookupOK then
                        exit;
                    cReposiciones.ReponerEnHueco(Rec, rItem."No.");
                    Message(PlanificadaMsg, rItem."No.", Rec."Cod. Bin");
                    CurrPage.Update(false);
                end;
            }
        }
        area(Navigation)
        {
            action(VerReposiciones)
            {
                Caption = 'Reposiciones';
                ToolTip = 'Abre las reposiciones de almacenamiento a picking.';
                Image = Navigate;
                RunObject = page "Reposiciones SGA";
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Proceso';

                actionref(Planificar_Promoted; Planificar) { }
                actionref(ReponerCon_Promoted; ReponerCon) { }
                actionref(VerReposiciones_Promoted; VerReposiciones) { }
            }
        }
    }

    var
        cReposicionesSituacion: Codeunit "Reposiciones SGA";
        Producto: Code[20];
        Situacion: Text;
        EstiloSituacion: Text;

    trigger OnAfterGetRecord()
    begin
        Situacion := cReposicionesSituacion.SituacionHueco(Rec, Producto);
        if Producto = '' then
            EstiloSituacion := 'Unfavorable'
        else
            EstiloSituacion := 'Favorable';
    end;
}
