namespace AntonioNadal.SGA;

using System.Text;

/// <summary>
/// Page Zonas SGA (ID 51105).
/// Mantenimiento de las zonas del almacén y de sus prioridades.
/// </summary>
page 51105 "Zonas SGA"
{
    Caption = 'Zonas SGA';
    PageType = List;
    SourceTable = "Zona SGA";
    UsageCategory = Administration;
    ApplicationArea = All;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Cod. Almacen"; Rec."Cod. Almacen")
                {
                    ToolTip = 'Almacén al que pertenece la zona.';
                    ApplicationArea = All;
                }
                field(Code; Rec.Code)
                {
                    ToolTip = 'Código de la zona.';
                    ApplicationArea = All;
                }
                field(Descripcion; Rec.Descripcion)
                {
                    ToolTip = 'Descripción de la zona.';
                    ApplicationArea = All;
                }
                field(Bloqueada; Rec.Bloqueada)
                {
                    ApplicationArea = All;
                }
                field(Playa; Rec.Playa)
                {
                    ApplicationArea = All;
                }
                field("Clase Articulo Reservada"; Rec."Clase Articulo Reservada")
                {
                    ApplicationArea = All;
                }
                field("Descripcion Reservada"; Rec."Descripcion Reservada")
                {
                    ApplicationArea = All;
                }
                field("No. Ubicaciones"; Rec."No. Ubicaciones")
                {
                    ToolTip = 'Número de ubicaciones asignadas a la zona.';
                    ApplicationArea = All;
                    DrillDown = true;
                }
            }
        }
    }

    actions
    {
        area(Navigation)
        {
            action(VerUbicaciones)
            {
                Caption = 'Ubicaciones SGA';
                ToolTip = 'Muestra las ubicaciones asignadas a esta zona.';
                ApplicationArea = All;
                Image = BinContent;
                RunObject = page "Ubicaciones SGA";
                RunPageLink = "Cod. Almacen" = field("Cod. Almacen"),
                              "Cod. Zona SGA" = field(Code);
            }
        }
        area(Promoted)
        {
            group(Category_Navigate)
            {
                Caption = 'Zona';

                actionref(VerUbicaciones_Promoted; VerUbicaciones)
                {
                }
            }
        }
    }

    /// <summary>
    /// Las zonas marcadas, como filtro de BC (A|B, A..C), para un lookup de selección múltiple.
    /// </summary>
    procedure GetSelectionFilter(): Text
    var
        rZona: Record "Zona SGA";
        cSeleccion: Codeunit SelectionFilterManagement;
        RecRef: RecordRef;
    begin
        CurrPage.SetSelectionFilter(rZona);
        RecRef.GetTable(rZona);
        exit(cSeleccion.GetSelectionFilter(RecRef, rZona.FieldNo(Code)));
    end;
}
