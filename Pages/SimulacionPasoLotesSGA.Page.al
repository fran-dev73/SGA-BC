namespace AntonioNadal.SGA;

/// <summary>
/// Page Simulacion Paso Lotes SGA (ID 51140).
/// Lo que haría el paso de los productos de SGA a lotes de BC (Cod. "Paso a Lotes SGA".Simular),
/// sin registrar nada: por producto y almacén, el stock de BC, lo contado en SGA, la diferencia
/// y la situación, y debajo los lotes que se crearían. Se calcula al abrir y con Actualizar.
/// </summary>
page 51140 "Simulacion Paso Lotes SGA"
{
    Caption = 'Simulación del paso a lotes SGA';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "Buffer Conciliacion SGA";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Lineas)
            {
                field("No. Producto"; Rec."No. Producto")
                {
                    ToolTip = 'Producto de SGA.';
                    StyleExpr = Estilo;
                }
                field(Descripcion; Rec.Descripcion)
                {
                }
                field("Cod. Almacen"; Rec."Cod. Almacen")
                {
                    ToolTip = 'Almacén de BC donde está el stock.';
                }
                field("No. Lote"; Rec."No. Lote")
                {
                    Caption = 'Lote';
                    ToolTip = 'Lote que se crearía en BC. En blanco, la línea resumen del producto en el almacén.';
                }
                field("Stock BC"; Rec."Stock BC")
                {
                    ToolTip = 'Stock del producto en el almacén según BC, en unidad base. Solo en la línea resumen.';
                }
                field("Stock SGA"; Rec."Stock SGA")
                {
                    Caption = 'Contado en SGA';
                    ToolTip = 'Lo que SGA tiene ubicado, en unidad base: en la línea resumen el total; en una línea de lote, lo de ese lote.';
                }
                field(Diferencia; Rec.Diferencia)
                {
                    ToolTip = 'Stock de BC menos lo contado en SGA. Solo en la línea resumen.';
                    StyleExpr = Estilo;
                }
                field("Unidad Medida Base"; Rec."Unidad Medida Base")
                {
                }
                field(Situacion; Rec.Situacion)
                {
                    StyleExpr = Estilo;
                }
                field("No Se Puede Pasar"; Rec."No Se Puede Pasar")
                {
                    Visible = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Actualizar)
            {
                Caption = 'Actualizar';
                ToolTip = 'Vuelve a calcular la simulación con el stock y el contenido de ahora.';
                Image = Refresh;

                trigger OnAction()
                begin
                    Calcular();
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Proceso';

                actionref(Actualizar_Promoted; Actualizar) { }
            }
        }
    }

    views
    {
        view(Resumen)
        {
            Caption = 'Solo resumen';
            Filters = where("No. Lote" = const(''));
        }
        view(Diferencias)
        {
            Caption = 'Con diferencia';
            Filters = where("No. Lote" = const(''), Diferencia = filter(<> 0));
        }
        view(NoSePueden)
        {
            Caption = 'No se pueden pasar';
            Filters = where("No Se Puede Pasar" = const(true));
        }
    }

    var
        Estilo: Text;

    trigger OnOpenPage()
    begin
        Calcular();
    end;

    trigger OnAfterGetRecord()
    begin
        Estilo := '';
        if Rec."No. Lote" <> '' then
            exit;
        if Rec."No Se Puede Pasar" then
            Estilo := 'Unfavorable'
        else
            if Rec.Diferencia <> 0 then
                Estilo := 'Attention'
            else
                Estilo := 'Strong';
    end;

    local procedure Calcular()
    var
        cPaso: Codeunit "Paso a Lotes SGA";
        AptosMsg: Label '%1 productos sin nada que impida pasarlos. Revise las diferencias y lo que no se puede pasar.', Comment = '%1 = número de productos';
    begin
        Message(AptosMsg, cPaso.Simular(Rec));
        if Rec.FindFirst() then;
    end;
}
