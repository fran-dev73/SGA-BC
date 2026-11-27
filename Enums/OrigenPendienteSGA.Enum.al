namespace AntonioNadal.SGA;

/// <summary>
/// Enum Origen Pendiente SGA (ID 51109).
/// De dónde viene lo que sale en "Pendiente de ubicar": qué metió en BC el stock sin ubicar (la
/// última entrada abierta del lote) o si lo sacó SGA de su ubicación. Lo calcula OrigenEntrada
/// de Cod. "Consulta Stock SGA".
/// </summary>
enum 51109 "Origen Pendiente SGA"
{
    Caption = 'Origen pendiente SGA';
    Extensible = false;

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; Compra)
    {
        Caption = 'Compra';
    }
    value(4; "Devolucion Venta")
    {
        Caption = 'Devolución de venta';
    }
    value(5; Ajuste)
    {
        Caption = 'Ajuste';
    }
    value(6; Traspaso)
    {
        Caption = 'Traspaso';
    }
    value(7; Ensamblado)
    {
        Caption = 'Ensamblado';
    }
    value(8; "Devolucion Consumo")
    {
        Caption = 'Devolución de consumo';
    }
    value(9; Produccion)
    {
        Caption = 'Producción';
    }
    value(10; "Quitado en SGA")
    {
        Caption = 'Quitado en SGA';
    }
    value(11; Otro)
    {
        Caption = 'Otro';
    }
}
