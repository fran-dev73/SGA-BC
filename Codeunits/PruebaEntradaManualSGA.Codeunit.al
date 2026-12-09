namespace AntonioNadal.SGA;

using System.Utilities;

/// <summary>
/// Codeunit Prueba Entrada Manual SGA (ID 51118).
/// SOLO PARA ENTORNOS DE PRUEBA: da error fuera de un sandbox. Se borra al terminar las pruebas
/// del paso a lotes.
///
/// Deja el contenido de SGA como si se hubiera hecho la entrada manual, partiendo de la carga
/// inicial (que cuadra exacto con BC y deja sin lote lo que no lleva lotes de BC):
///   1. a los palés sin lote de productos sin lotes de BC les pone un lote inventado (LoteManual),
///      como si el operario lo hubiera tecleado;
///   2. crea diferencias con BC en una muestra fija de productos (siempre los mismos, por su
///      orden): 1 de cada 10 con un palé de menos, 1 de cada 20 con un palé de más y 1 de cada 20
///      sin contar.
/// Todo pasa por Cod. "Gestion Contenido SGA" (recuentos y altas), así que queda en los
/// movimientos. No toca el stock de BC. Las líneas con reserva no se tocan.
/// </summary>
codeunit 51118 "Prueba Entrada Manual SGA"
{
    /// <summary>
    /// Prepara la prueba en el almacén por defecto y devuelve un resumen de lo hecho.
    /// </summary>
    procedure Preparar(): Text
    var
        rConfig: Record "Config. SGA";
        cConfirmMgt: Codeunit "Confirm Management";
        YaPreparadaErr: Label 'La prueba de entrada manual ya está preparada. Para repetirla, inicialice el contenido y vuelva a hacer la carga inicial.';
        ConfirmarQst: Label 'Se cambiará el contenido de SGA del almacén %1 para simular una entrada manual: lotes inventados en lo que no tiene lote y diferencias con BC en una muestra de productos. El stock de BC no cambia. ¿Desea continuar?', Comment = '%1 = almacén';
        ResumenTxt: Label 'Palés con lote inventado: %1.\Productos con un palé de menos: %2.\Productos con un palé de más: %3.\Productos sin contar: %4.', Comment = '%1 = palés, %2, %3 y %4 = productos';
    begin
        rConfig.ComprobarEntornoPruebas();
        rConfig.ComprobarCargaAbierta();
        rConfig.TestField("Almacen por Defecto");
        rConfig.ComprobarContenidoCargado(rConfig."Almacen por Defecto");
        if YaPreparada(rConfig."Almacen por Defecto") then
            Error(YaPreparadaErr);
        if not cConfirmMgt.GetResponseOrDefault(StrSubstNo(ConfirmarQst, rConfig."Almacen por Defecto"), false) then
            exit('');

        Almacen := rConfig."Almacen por Defecto";
        PonerLotes();
        CrearDiferencias();
        exit(StrSubstNo(ResumenTxt, ConLote, Faltan, Sobran, SinContar));
    end;

    /// <summary>
    /// Lote inventado de un producto, como el que teclearía el operario.
    /// </summary>
    local procedure LoteManual(prm_Producto: Code[20]): Code[50]
    begin
        exit(CopyStr('MAN-' + prm_Producto, 1, 50));
    end;

    /// <summary>
    /// La prueba deja sus movimientos con la descripción PruebaLbl; Inicializar contenido los borra.
    /// </summary>
    local procedure YaPreparada(prm_Almacen: Code[10]): Boolean
    var
        rMovimiento: Record "Movimiento Ubicacion SGA";
    begin
        rMovimiento.SetRange("Cod. Almacen", prm_Almacen);
        rMovimiento.SetRange(Descripcion, PruebaLbl);
        exit(not rMovimiento.IsEmpty());
    end;

    local procedure PonerLotes()
    var
        TempPales: Record "Contenido Ubicacion SGA" temporary;
        rContenido: Record "Contenido Ubicacion SGA";
        cantidad: Decimal;
    begin
        // Primero se apunta lo que hay que cambiar: cambiarlo mientras se recorre movería el cursor.
        rContenido.SetRange("Cod. Almacen", Almacen);
        rContenido.SetRange("No. Lote", '');
        rContenido.SetRange("Cantidad Reservada", 0);
        CopiarPales(rContenido, TempPales);

        if TempPales.FindSet() then
            repeat
                if not cStock.LoteEstandar(TempPales."No. Producto") then begin
                    // El palé sin lote sale con un recuento a cero y vuelve a entrar, en la misma
                    // ubicación, con su SSCC y su unidad, con el lote inventado.
                    cantidad := TempPales."Cantidad Base" / cUM.FactorUM(TempPales."No. Producto", TempPales."Cod. Unidad Medida");
                    cContenido.RegistrarRecuento(Almacen, TempPales."Cod. Bin", TempPales."No. Producto", '', TempPales.SSCC, 0, PruebaLbl);
                    cContenido.RegistrarAjuste("Tipo Mov. Ubicacion SGA"::"Carga Inicial", Almacen, TempPales."Cod. Bin", TempPales."No. Producto",
                                               LoteManual(TempPales."No. Producto"), TempPales.SSCC, TempPales."Cod. Unidad Medida", cantidad, PruebaLbl);
                    ConLote += 1;
                end;
            until TempPales.Next() = 0;
    end;

    local procedure CrearDiferencias()
    var
        TempPales: Record "Contenido Ubicacion SGA" temporary;
        rContenido: Record "Contenido Ubicacion SGA";
        productos: List of [Code[20]];
        producto: Code[20];
        n: Integer;
    begin
        rContenido.SetRange("Cod. Almacen", Almacen);
        rContenido.SetRange("Cantidad Reservada", 0);
        CopiarPales(rContenido, TempPales);

        // Los productos en orden: la muestra sale siempre igual.
        TempPales.SetCurrentKey("No. Producto", "Cod. Almacen", "No. Lote");
        if TempPales.FindSet() then
            repeat
                if not productos.Contains(TempPales."No. Producto") then
                    productos.Add(TempPales."No. Producto");
            until TempPales.Next() = 0;

        foreach producto in productos do begin
            n += 1;
            TempPales.SetRange("No. Producto", producto);
            TempPales.FindFirst();
            case true of
                n mod 10 = 0:
                    begin
                        QuitarPale(TempPales);
                        Faltan += 1;
                    end;
                n mod 20 = 5:
                    begin
                        // Otro palé igual que el primero, en su misma ubicación y sin SSCC.
                        cContenido.RegistrarAjuste("Tipo Mov. Ubicacion SGA"::"Carga Inicial", Almacen, TempPales."Cod. Bin", producto, TempPales."No. Lote", '',
                                                   TempPales."Cod. Unidad Medida", TempPales."Cantidad Base" / cUM.FactorUM(producto, TempPales."Cod. Unidad Medida"), PruebaLbl);
                        Sobran += 1;
                    end;
                n mod 20 = 15:
                    begin
                        repeat
                            QuitarPale(TempPales);
                        until TempPales.Next() = 0;
                        SinContar += 1;
                    end;
            end;
        end;
    end;

    local procedure QuitarPale(var prm_Pale: Record "Contenido Ubicacion SGA" temporary)
    begin
        cContenido.RegistrarRecuento(Almacen, prm_Pale."Cod. Bin", prm_Pale."No. Producto", prm_Pale."No. Lote", prm_Pale.SSCC, 0, PruebaLbl);
    end;

    local procedure CopiarPales(var prm_Contenido: Record "Contenido Ubicacion SGA"; var prm_Pales: Record "Contenido Ubicacion SGA" temporary)
    begin
        prm_Pales.Reset();
        prm_Pales.DeleteAll();
        if prm_Contenido.FindSet() then
            repeat
                prm_Pales := prm_Contenido;
                prm_Pales.Insert();
            until prm_Contenido.Next() = 0;
    end;

    var
        cContenido: Codeunit "Gestion Contenido SGA";
        cStock: Codeunit "Consulta Stock SGA";
        cUM: Codeunit "Unidades Producto SGA";
        Almacen: Code[10];
        ConLote: Integer;
        Faltan: Integer;
        Sobran: Integer;
        SinContar: Integer;
        PruebaLbl: Label 'Prueba de entrada manual';
}
