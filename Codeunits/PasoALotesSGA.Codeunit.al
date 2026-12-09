namespace AntonioNadal.SGA;

using Microsoft.Assembly.Document;
using Microsoft.Inventory.Tracking;
using Microsoft.Inventory.Transfer;
using Microsoft.Purchases.Document;

/// <summary>
/// Codeunit Paso a Lotes SGA (ID 51117).
/// Paso de los productos de SGA a seguimiento por lote de BC partiendo de la entrada manual en
/// SGA: lo que se ha contado y ubicado con su lote (Alta de stock, Ubicar producto) es lo que
/// manda. Hoy solo simula (Simular): no registra ni cambia nada.
///
/// Por cada producto de SGA y almacén con stock en BC o contenido en SGA, una línea resumen (sin
/// lote) con el stock de BC, lo contado en SGA, la diferencia y la situación, y debajo una línea
/// por cada lote que se crearía en BC con lo que SGA tiene de él. Lo contado sin lote tomaría el
/// lote inicial (LoteInicial). Un producto que ya lleva lotes de BC no se toca.
/// </summary>
codeunit 51117 "Paso a Lotes SGA"
{
    /// <summary>
    /// Deja en prm_Resultado (temporal) lo que haría el paso a lotes y devuelve cuántos productos
    /// se podrían pasar.
    /// </summary>
    procedure Simular(var prm_Resultado: Record "Buffer Conciliacion SGA" temporary) aptos: Integer
    var
        TempStock: Record "Buffer Conciliacion SGA" temporary;
        rConfig: Record "Config. SGA";
        producto: Code[20];
        almacen: Code[10];
        lote: Code[50];
        stockBC: Decimal;
        stockSGA: Decimal;
        esSGA: Boolean;
        conLote: Boolean;
        bloqueos: Text;
        LoteNuevoTxt: Label 'Lote que se crearía en BC con lo contado en SGA.';
    begin
        rConfig.ComprobarContenidoCargado('');
        prm_Resultado.Reset();
        prm_Resultado.DeleteAll();
        cStock.LeerStockConLotesSGA(TempStock);
        // Sin producto, AnadirResumen no añade nada: así el primero no cierra a uno anterior.
        producto := '';
        almacen := '';
        stockBC := 0;
        stockSGA := 0;

        // Por la clave: producto, almacén y lote; el lote en blanco va primero en cada almacén.
        if TempStock.FindSet() then
            repeat
                if TempStock."No. Producto" <> producto then begin
                    AnadirResumen(prm_Resultado, producto, almacen, stockBC, stockSGA, esSGA, conLote, bloqueos);
                    producto := TempStock."No. Producto";
                    almacen := TempStock."Cod. Almacen";
                    Usuario := TempStock."Cod. Usuario";
                    stockBC := 0;
                    stockSGA := 0;
                    bloqueos := '';
                    esSGA := cStock.EsProductoSGA(producto, cUM);
                    if esSGA then begin
                        conLote := cStock.LoteEstandar(producto);
                        if not conLote then
                            bloqueos := MotivosBloqueo(producto);
                        if not conLote and (bloqueos = '') then
                            aptos += 1;
                    end;
                end else
                    if TempStock."Cod. Almacen" <> almacen then begin
                        AnadirResumen(prm_Resultado, producto, almacen, stockBC, stockSGA, esSGA, conLote, bloqueos);
                        almacen := TempStock."Cod. Almacen";
                        stockBC := 0;
                        stockSGA := 0;
                    end;

                if esSGA then begin
                    stockBC += TempStock."Stock BC";
                    stockSGA += TempStock."Stock SGA";
                    if not conLote and (TempStock."Stock SGA" <> 0) then begin
                        lote := TempStock."No. Lote";
                        if lote = '' then
                            lote := LoteInicial();
                        AnadirLinea(prm_Resultado, TempStock, lote, 0, TempStock."Stock SGA", LoteNuevoTxt);
                    end;
                end;
            until TempStock.Next() = 0;
        AnadirResumen(prm_Resultado, producto, almacen, stockBC, stockSGA, esSGA, conLote, bloqueos);
    end;

    /// <summary>
    /// Lote que se da en BC a lo que se pasa sin lote: lo contado en SGA sin lote y el stock que
    /// no está en SGA. INI más la fecha de trabajo (INI20261205).
    /// </summary>
    procedure LoteInicial(): Code[50]
    begin
        exit(CopyStr('INI' + Format(WorkDate(), 0, '<Year4><Month,2><Day,2>'), 1, 50));
    end;

    /// <summary>
    /// La línea resumen de un producto en un almacén: stock de BC, lo contado en SGA, la
    /// diferencia y qué pasaría. Sin producto (antes del primero) o si SGA no lo lleva, nada.
    /// </summary>
    local procedure AnadirResumen(var prm_Resultado: Record "Buffer Conciliacion SGA" temporary; prm_Producto: Code[20]; prm_Almacen: Code[10]; prm_StockBC: Decimal; prm_StockSGA: Decimal; prm_EsSGA: Boolean; prm_ConLote: Boolean; prm_Bloqueos: Text)
    var
        TempPlantilla: Record "Buffer Conciliacion SGA" temporary;
        situacion: Text;
        YaConLoteTxt: Label 'Ya lleva lotes de BC: no se toca.';
        BloqueadoTxt: Label 'No se puede pasar: %1.', Comment = '%1 = lo que lo impide';
        NegativoTxt: Label 'No se puede pasar: stock negativo en BC.';
        CuadraTxt: Label 'Cuadra: BC y SGA tienen lo mismo.';
        SinContarTxt: Label 'No está contado en SGA: entraría todo con el lote %1.', Comment = '%1 = lote inicial';
        DiferenciaTxt: Label 'Diferencia entre BC y SGA: falta decidir cómo se regulariza.';
    begin
        if (prm_Producto = '') or not prm_EsSGA then
            exit;

        case true of
            prm_ConLote:
                situacion := YaConLoteTxt;
            prm_Bloqueos <> '':
                situacion := StrSubstNo(BloqueadoTxt, prm_Bloqueos);
            prm_StockBC < 0:
                situacion := NegativoTxt;
            prm_StockBC = prm_StockSGA:
                situacion := CuadraTxt;
            prm_StockSGA = 0:
                situacion := StrSubstNo(SinContarTxt, LoteInicial());
            else
                situacion := DiferenciaTxt;
        end;

        TempPlantilla."Cod. Usuario" := Usuario;
        TempPlantilla."No. Producto" := prm_Producto;
        TempPlantilla."Cod. Almacen" := prm_Almacen;
        TempPlantilla."Unidad Medida Base" := cUM.UMBase(prm_Producto);
        AnadirLinea(prm_Resultado, TempPlantilla, '', prm_StockBC, prm_StockSGA, situacion);
        prm_Resultado."No Se Puede Pasar" := (prm_Bloqueos <> '') or (prm_StockBC < 0);
        prm_Resultado.Modify();
    end;

    local procedure AnadirLinea(var prm_Resultado: Record "Buffer Conciliacion SGA" temporary; prm_Origen: Record "Buffer Conciliacion SGA" temporary; prm_Lote: Code[50]; prm_StockBC: Decimal; prm_StockSGA: Decimal; prm_Situacion: Text)
    begin
        // Lo contado sin lote cae en el lote inicial: si el producto ya tenía ese lote en SGA, se
        // suma a su línea.
        if prm_Resultado.Get(prm_Origen."Cod. Usuario", prm_Origen."No. Producto", prm_Origen."Cod. Almacen", prm_Lote) then begin
            prm_Resultado."Stock SGA" += prm_StockSGA;
            prm_Resultado.Modify();
            exit;
        end;
        prm_Resultado.Init();
        prm_Resultado."Cod. Usuario" := prm_Origen."Cod. Usuario";
        prm_Resultado."No. Producto" := prm_Origen."No. Producto";
        prm_Resultado."Cod. Almacen" := prm_Origen."Cod. Almacen";
        prm_Resultado."No. Lote" := prm_Lote;
        prm_Resultado."Unidad Medida Base" := prm_Origen."Unidad Medida Base";
        prm_Resultado."Stock BC" := prm_StockBC;
        prm_Resultado."Stock SGA" := prm_StockSGA;
        // Solo el resumen compara: en una línea de lote, BC aún no tiene ese lote.
        if prm_Lote = '' then
            prm_Resultado.CalcularDiferencia();
        prm_Resultado.Situacion := CopyStr(prm_Situacion, 1, MaxStrLen(prm_Resultado.Situacion));
        prm_Resultado.Insert();
    end;

    /// <summary>
    /// Lo que impide pasar el producto a lotes, separado por comas; en blanco si nada. BC no deja
    /// cambiar el código de seguimiento con pedidos o devoluciones de compra abiertos, y con
    /// traspasos, reservas, órdenes de picking o ensamblados a medias el stock no se puede sacar
    /// y volver a entrar entero.
    /// </summary>
    local procedure MotivosBloqueo(prm_Producto: Code[20]) motivos: Text
    var
        rLinCompra: Record "Purchase Line";
        rLinTraspaso: Record "Transfer Line";
        rReserva: Record "Reservation Entry";
        rLinPicking: Record "Linea Orden Picking SGA";
        rCabEnsamblado: Record "Assembly Header";
        rLinEnsamblado: Record "Assembly Line";
        ComprasTxt: Label 'pedidos o devoluciones de compra abiertos';
        TraspasosTxt: Label 'traspasos sin terminar';
        ReservasTxt: Label 'reservas o seguimiento pendiente';
        PickingTxt: Label 'órdenes de picking SGA sin terminar';
        EnsambladosTxt: Label 'ensamblados abiertos';
    begin
        rLinCompra.SetFilter("Document Type", '%1|%2', rLinCompra."Document Type"::Order, rLinCompra."Document Type"::"Return Order");
        rLinCompra.SetRange(Type, rLinCompra.Type::Item);
        rLinCompra.SetRange("No.", prm_Producto);
        if not rLinCompra.IsEmpty() then
            AnadirMotivo(motivos, ComprasTxt);

        rLinTraspaso.SetRange("Item No.", prm_Producto);
        rLinTraspaso.SetFilter("Outstanding Quantity", '<>%1', 0);
        if rLinTraspaso.IsEmpty() then begin
            rLinTraspaso.SetRange("Outstanding Quantity");
            rLinTraspaso.SetFilter("Qty. in Transit", '<>%1', 0);
        end;
        if not rLinTraspaso.IsEmpty() then
            AnadirMotivo(motivos, TraspasosTxt);

        rReserva.SetRange("Item No.", prm_Producto);
        if not rReserva.IsEmpty() then
            AnadirMotivo(motivos, ReservasTxt);

        rLinPicking.SetRange("No. Producto", prm_Producto);
        rLinPicking.FiltrarPendientes();
        if not rLinPicking.IsEmpty() then
            AnadirMotivo(motivos, PickingTxt);

        rCabEnsamblado.SetRange("Document Type", rCabEnsamblado."Document Type"::Order);
        rCabEnsamblado.SetRange("Item No.", prm_Producto);
        rLinEnsamblado.SetRange("Document Type", rLinEnsamblado."Document Type"::Order);
        rLinEnsamblado.SetRange(Type, rLinEnsamblado.Type::Item);
        rLinEnsamblado.SetRange("No.", prm_Producto);
        if not rCabEnsamblado.IsEmpty() or not rLinEnsamblado.IsEmpty() then
            AnadirMotivo(motivos, EnsambladosTxt);
    end;

    local procedure AnadirMotivo(var prm_Motivos: Text; prm_Motivo: Text)
    begin
        if prm_Motivos <> '' then
            prm_Motivos += ', ';
        prm_Motivos += prm_Motivo;
    end;

    var
        // Una instancia para toda la simulación, con lo ya leído de cada producto.
        cStock: Codeunit "Consulta Stock SGA";
        cUM: Codeunit "Unidades Producto SGA";
        // El usuario de las filas leídas: el resumen va con la misma clave que sus lotes.
        Usuario: Code[50];
}
