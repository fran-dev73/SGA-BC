namespace AntonioNadal.SGA;

/// <summary>
/// Page Plan Ubicacion SGA Subpag (ID 51130).
/// Tabla de "Ubicar producto" con el desglose propuesto: un trozo por línea, su hueco y si se ha
/// podido ubicar o por qué no. Comparte la tabla temporal con la página madre (Cargar), así que
/// lo que se cambia aquí lo ve ella al confirmar.
/// </summary>
page 51130 "Plan Ubicacion SGA Subpag"
{
    Caption = 'Desglose SGA';
    PageType = ListPart;
    SourceTable = "Linea Ubicacion SGA";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Lineas)
            {
                field(Paso; Rec.Paso)
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Qué parte de la mercancía es: cada palé, las cajas o las unidades sueltas.';
                }
                field(Cantidad; Rec.Cantidad)
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Cuánto, en la unidad de la línea.';
                }
                field("Cod. Unidad Medida"; Rec."Cod. Unidad Medida")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Unidad en la que se ubica: palé, unidad de venta o unidad base.';
                }
                field(SSCC; Rec.SSCC)
                {
                    ApplicationArea = All;
                    Editable = Rec.Estado <> Rec.Estado::Ubicado;
                }
                field("Ubicacion Propuesta"; Rec."Ubicacion Propuesta")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Hueco que propone el sistema.';
                }
                field("Ubicacion Confirmada"; Rec."Ubicacion Confirmada")
                {
                    ApplicationArea = All;
                    Editable = Rec.Estado <> Rec.Estado::Ubicado;
                    Style = Strong;
                    ToolTip = 'Hueco en el que se deja. Sale el propuesto; escanee o teclee otro si lo deja en otro sitio.';
                }
                field("Ubicacion Leida"; Rec."Ubicacion Leida")
                {
                    ApplicationArea = All;
                    Editable = Rec.Estado <> Rec.Estado::Ubicado;
                    Visible = ExigeConfirmar;
                }
                field(Estado; Rec.Estado)
                {
                    ApplicationArea = All;
                    Editable = false;
                    StyleExpr = EstiloLinea;
                    ToolTip = 'Pendiente de confirmar, ya ubicado o sin sitio.';
                }
                field(Motivo; Rec.Motivo)
                {
                    ApplicationArea = All;
                    Editable = false;
                    StyleExpr = EstiloLinea;
                    ToolTip = 'Por qué se propone ese hueco o por qué no se puede ubicar.';
                }
            }
        }
    }

    var
        EstiloLinea: Text;
        ExigeConfirmar: Boolean;

    trigger OnOpenPage()
    var
        rConfig: Record "Config. SGA";
    begin
        // La columna de lectura solo hace falta si la configuración exige confirmar la ubicación.
        rConfig.ObtenerConfig();
        ExigeConfirmar := rConfig."Exigir Confirmar Ubicacion";
    end;

    trigger OnAfterGetRecord()
    begin
        EstiloLinea := Rec.EstiloEstado();
    end;

    /// <summary>
    /// Enseña las líneas de la madre compartiendo su tabla temporal.
    /// </summary>
    procedure Cargar(var prm_Lineas: Record "Linea Ubicacion SGA")
    begin
        Rec.Copy(prm_Lineas, true);
        Rec.Reset();
        if Rec.FindFirst() then;
        CurrPage.Update(false);
    end;

    /// <summary>
    /// Línea seleccionada. 0 si no hay ninguna.
    /// </summary>
    procedure LineaActual(): Integer
    begin
        exit(Rec.Linea);
    end;
}
