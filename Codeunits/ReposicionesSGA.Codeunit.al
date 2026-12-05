namespace AntonioNadal.SGA;

/// <summary>
/// Codeunit Reposiciones SGA (ID 51113).
/// Decide qué hay que llevar de almacenamiento a picking y adónde, siempre que haya stock
/// disponible en almacenamiento. Se planifica:
///   - en cuanto una ubicación de picking se queda a cero de un producto (ReubicarSiSeVacia, que
///     lanza Cod. "Gestion Contenido SGA" con cualquier movimiento que saque de ella): a la
///     misma ubicación si la sigue admitiendo, aunque el producto quede en otra de picking, y
///     salvo que ya tenga una reubicación pendiente hacia ella;
///   - en el proceso periódico (PlanificarAlmacen; OnRun lo lanza desde la cola de proyectos):
///     primero cada hueco de picking vacío sin reposición en camino, con su producto fijo o, sin
///     él, con el último que tuvo si no está ya en otro picking (ProductoParaHueco); después los
///     productos que no tienen nada en ninguna ubicación de picking ni reubicación pendiente,
///     también los que nunca han tenido ubicación de picking, de más a menos palés salidos en el
///     último cálculo ABC y luego el resto;
///   - a mano, con el producto que se elige para un hueco (ReponerEnHueco, desde la lista
///     Huecos de picking vacíos SGA, que enseña qué pasa con cada uno con SituacionHueco).
/// Se trae de almacenamiento el primer contenido en el orden de la estrategia de picking (FEFO,
/// FIFO…), un palé como mucho. El destino lo elige la propuesta de siempre limitada a picking
/// (Cod. "Gestion Ubicaciones SGA".ProponerEnPicking, estrategia Estándar): la ubicación fija del
/// producto, si no consolidar y si no la primera libre, con su capacidad, mezcla y bloqueo.
///
/// La reubicación es una parada de una orden de origen Reposicion (Cod. "Gestion Picking SGA".
/// AnadirReubicacion): reserva el stock de origen, se asigna, se prepara y se confirma como
/// cualquier picking, y al confirmarla se traslada el stock al destino.
/// </summary>
codeunit 51113 "Reposiciones SGA"
{
    Access = Public;

    trigger OnRun()
    begin
        PlanificarAlmacen();
    end;

    /// <summary>
    /// Planifica las reubicaciones del almacén por defecto de la configuración: los huecos de
    /// picking vacíos con su producto fijo o el último que tuvieron, y después los productos con
    /// stock disponible en almacenamiento y nada en picking que no tengan ya una pendiente, los
    /// de más rotación primero. Devuelve cuántas ha planificado.
    /// </summary>
    procedure PlanificarAlmacen() planificadas: Integer
    var
        rConfig: Record "Config. SGA";
        rUbicacion: Record "Ubicacion SGA";
        rContenido: Record "Contenido Ubicacion SGA";
        rCalculo: Record "Calculo ABC SGA";
        rLineaABC: Record "Clasificacion ABC SGA";
        enPicking: Dictionary of [Code[20], Boolean];
        sinPicking: Dictionary of [Code[20], Boolean];
        producto: Code[20];
        cantidad: Decimal;
        noCalculo: Integer;
        almacen: Code[10];
        motivo: Text;
        AlmacenObligatorioErr: Label 'Ponga el almacén por defecto en la configuración de SGA.';
    begin
        almacen := rConfig.AlmacenODefecto('');
        if almacen = '' then
            Error(AlmacenObligatorioErr);

        // 1. Cada hueco de picking vacío sin reposición en camino, con su producto fijo o con el
        // último que tuvo (ProductoParaHueco).
        rUbicacion.FiltrarPickingVacias(almacen);
        rUbicacion.SetLoadFields("Producto Fijo");
        if rUbicacion.FindSet() then
            repeat
                if not ReposicionPendienteHacia(rUbicacion, producto) then
                    if ProductoParaHueco(rUbicacion, rContenido, cantidad, motivo) then begin
                        cPicking.AnadirReubicacion(rContenido, cantidad, rUbicacion."Cod. Bin");
                        planificadas += 1;
                    end;
            until rUbicacion.Next() = 0;

        // 2. Los productos con stock en almacenamiento y nada en picking. Una pasada por el
        // contenido de picking y otra por el de almacenamiento: no se consulta producto a producto.
        Clear(rContenido);
        rContenido.SetRange("Cod. Almacen", almacen);
        rContenido.SetRange("Tipo Ubicacion", rContenido."Tipo Ubicacion"::Picking);
        rContenido.SetLoadFields("No. Producto");
        if rContenido.FindSet() then
            repeat
                if not enPicking.ContainsKey(rContenido."No. Producto") then
                    enPicking.Add(rContenido."No. Producto", true);
            until rContenido.Next() = 0;

        rContenido.SetRange("Tipo Ubicacion", rContenido."Tipo Ubicacion"::Almacenamiento);
        rContenido.FiltrarCogible();
        if rContenido.FindSet() then
            repeat
                if not enPicking.ContainsKey(rContenido."No. Producto") then
                    if not sinPicking.ContainsKey(rContenido."No. Producto") then
                        sinPicking.Add(rContenido."No. Producto", true);
            until rContenido.Next() = 0;

        // Primero los de más palés salidos en el último cálculo ABC: cogen los primeros huecos del
        // recorrido. Después el resto.
        noCalculo := rCalculo.UltimoDelAlmacen(almacen);
        if noCalculo <> 0 then begin
            rLineaABC.SetCurrentKey("No. Calculo", "Palets Salidos");
            rLineaABC.Ascending(false);
            rLineaABC.SetRange("No. Calculo", noCalculo);
            rLineaABC.SetFilter("Palets Salidos", '>0');
            rLineaABC.SetLoadFields("No. Producto");
            if rLineaABC.FindSet() then
                repeat
                    if sinPicking.Remove(rLineaABC."No. Producto") then
                        if Planificar(almacen, rLineaABC."No. Producto", '') then
                            planificadas += 1;
                until rLineaABC.Next() = 0;
        end;
        foreach producto in sinPicking.Keys() do
            if Planificar(almacen, producto, '') then
                planificadas += 1;
    end;

    /// <summary>
    /// Qué va a pasar con un hueco de picking vacío, para la lista Huecos de picking vacíos SGA:
    /// tiene una reposición en camino, la próxima planificación lo repondrá (con su producto fijo
    /// o el último que tuvo) o por qué no se rellena solo. prm_Producto: el que va o irá.
    /// </summary>
    procedure SituacionHueco(var prm_Ubicacion: Record "Ubicacion SGA"; var prm_Producto: Code[20]): Text
    var
        rContenido: Record "Contenido Ubicacion SGA";
        cantidad: Decimal;
        motivo: Text;
        PendienteTxt: Label 'Reposición pendiente.';
        ProximaTxt: Label 'Se repondrá en la próxima planificación: %1.', Comment = '%1 = por qué ese producto (producto fijo o último que tuvo)';
        SinCandidatoTxt: Label '%1 Ningún producto que falte en picking tiene stock en almacenamiento y cabe aquí. Elija uno con Reponer con.', Comment = '%1 = por qué no se repone el último producto que tuvo';
    begin
        if ReposicionPendienteHacia(prm_Ubicacion, prm_Producto) then
            exit(PendienteTxt);
        if ProductoParaHueco(prm_Ubicacion, rContenido, cantidad, motivo) then begin
            prm_Producto := rContenido."No. Producto";
            exit(StrSubstNo(ProximaTxt, motivo));
        end;
        prm_Producto := '';
        // Una ubicación con producto fijo solo admite ese producto.
        if prm_Ubicacion."Producto Fijo" <> '' then
            exit(motivo);
        exit(StrSubstNo(SinCandidatoTxt, motivo));
    end;

    /// <summary>
    /// Repone a mano un hueco de picking con el producto que se elige (Reponer con, en Huecos de
    /// picking vacíos SGA): un palé como mucho, de almacenamiento y en el orden de la estrategia
    /// de picking. Error si el hueco ya tiene una reposición en camino, si el producto no tiene
    /// stock en almacenamiento o si el hueco no lo admite.
    /// </summary>
    procedure ReponerEnHueco(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20])
    var
        rContenido: Record "Contenido Ubicacion SGA";
        pendiente: Code[20];
        cantidad: Decimal;
        motivo: Text;
        YaPendienteErr: Label 'La ubicación %1 ya tiene una reposición pendiente de %2.', Comment = '%1 = ubicación, %2 = producto';
    begin
        if ReposicionPendienteHacia(prm_Ubicacion, pendiente) then
            Error(YaPendienteErr, prm_Ubicacion."Cod. Bin", pendiente);
        if not PuedeReponer(prm_Ubicacion, prm_Producto, rContenido, cantidad, motivo) then
            Error(motivo);
        cPicking.AnadirReubicacion(rContenido, cantidad, prm_Ubicacion."Cod. Bin");
    end;

    /// <summary>
    /// Con qué producto se rellena solo un hueco de picking vacío: su producto fijo; sin él, el
    /// último que tuvo, si no está ya en otra ubicación de picking ni va hacia una. Con true,
    /// prm_Contenido es lo que se trae, prm_Cantidad cuánto y prm_Motivo por qué ese producto;
    /// con false, prm_Motivo dice por qué no.
    /// </summary>
    local procedure ProductoParaHueco(var prm_Ubicacion: Record "Ubicacion SGA"; var prm_Contenido: Record "Contenido Ubicacion SGA"; var prm_Cantidad: Decimal; var prm_Motivo: Text): Boolean
    var
        rMovimiento: Record "Movimiento Ubicacion SGA";
        rLineaPicking: Record "Linea Orden Picking SGA";
        rContenido: Record "Contenido Ubicacion SGA";
        motivo: Text;
        FijoTxt: Label 'producto fijo';
        UltimoTxt: Label 'último producto que tuvo';
        ConMotivoTxt: Label 'Su %1: %2', Comment = '%1 = producto fijo o último producto que tuvo, %2 = por qué no se puede reponer';
        NuncaTxt: Label 'No ha tenido nunca producto.';
        EnOtroPickingTxt: Label '%1 ya está en otra ubicación de picking o tiene una reposición hacia otra.', Comment = '%1 = producto';
    begin
        if prm_Ubicacion."Producto Fijo" <> '' then begin
            if PuedeReponer(prm_Ubicacion, prm_Ubicacion."Producto Fijo", prm_Contenido, prm_Cantidad, motivo) then begin
                prm_Motivo := FijoTxt;
                exit(true);
            end;
            prm_Motivo := StrSubstNo(ConMotivoTxt, FijoTxt, motivo);
            exit(false);
        end;

        // El último que salió de ella: es el que la dejó vacía.
        rMovimiento.SetCurrentKey("Cod. Almacen", "Cod. Bin Origen", "Fecha Registro");
        rMovimiento.SetRange("Cod. Almacen", prm_Ubicacion."Cod. Almacen");
        rMovimiento.SetRange("Cod. Bin Origen", prm_Ubicacion."Cod. Bin");
        rMovimiento.SetLoadFields("No. Producto");
        if not rMovimiento.FindLast() then begin
            prm_Motivo := NuncaTxt;
            exit(false);
        end;

        rContenido.SetRange("Cod. Almacen", prm_Ubicacion."Cod. Almacen");
        rContenido.SetRange("Tipo Ubicacion", rContenido."Tipo Ubicacion"::Picking);
        rContenido.SetRange("No. Producto", rMovimiento."No. Producto");
        rContenido.SetFilter("Cantidad Base", '>%1', 0);
        if not rContenido.IsEmpty() or rLineaPicking.HayReposicionPendiente(prm_Ubicacion."Cod. Almacen", '', rMovimiento."No. Producto", false) then begin
            prm_Motivo := StrSubstNo(ConMotivoTxt, UltimoTxt, StrSubstNo(EnOtroPickingTxt, rMovimiento."No. Producto"));
            exit(false);
        end;

        if PuedeReponer(prm_Ubicacion, rMovimiento."No. Producto", prm_Contenido, prm_Cantidad, motivo) then begin
            prm_Motivo := UltimoTxt;
            exit(true);
        end;
        prm_Motivo := StrSubstNo(ConMotivoTxt, UltimoTxt, motivo);
        exit(false);
    end;

    /// <summary>
    /// Si se puede traer prm_Producto de almacenamiento a la ubicación de picking: con true,
    /// prm_Contenido es la línea de origen (BuscarOrigen) y prm_Cantidad lo que se trae
    /// (CantidadAReponer); con false, prm_Motivo dice por qué no.
    /// </summary>
    local procedure PuedeReponer(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]; var prm_Contenido: Record "Contenido Ubicacion SGA"; var prm_Cantidad: Decimal; var prm_Motivo: Text): Boolean
    var
        SinStockTxt: Label '%1 no tiene stock disponible en almacenamiento.', Comment = '%1 = producto';
        NoAdmiteTxt: Label 'la ubicación no admite %1 (zona, producto fijo, mezcla o capacidad).', Comment = '%1 = producto';
    begin
        if not BuscarOrigen(prm_Ubicacion."Cod. Almacen", prm_Producto, prm_Contenido) then begin
            prm_Motivo := StrSubstNo(SinStockTxt, prm_Producto);
            exit(false);
        end;
        prm_Cantidad := CantidadAReponer(prm_Contenido);
        if not cUbicaciones.AdmiteEnPicking(prm_Ubicacion."Cod. Almacen", prm_Ubicacion."Cod. Bin", prm_Producto, prm_Contenido."No. Lote", prm_Cantidad) then begin
            prm_Motivo := StrSubstNo(NoAdmiteTxt, prm_Producto);
            exit(false);
        end;
        exit(true);
    end;

    /// <summary>
    /// Si hay una reposición sin terminar hacia la ubicación, de cualquier producto; en
    /// prm_Producto, el suyo.
    /// </summary>
    local procedure ReposicionPendienteHacia(var prm_Ubicacion: Record "Ubicacion SGA"; var prm_Producto: Code[20]): Boolean
    var
        rLineaPicking: Record "Linea Orden Picking SGA";
    begin
        prm_Producto := '';
        rLineaPicking.SetRange("Cod. Almacen", prm_Ubicacion."Cod. Almacen");
        rLineaPicking.SetRange("Cod. Bin Destino", prm_Ubicacion."Cod. Bin");
        rLineaPicking.FiltrarPendientes();
        rLineaPicking.SetLoadFields("No. Producto");
        if not rLineaPicking.FindFirst() then
            exit(false);
        prm_Producto := rLineaPicking."No. Producto";
        exit(true);
    end;

    /// <summary>
    /// Lo que se trae de una línea de almacenamiento: un palé como mucho, que es lo que cabe en
    /// un picking de un palé y lo que lleva un viaje. Sin palé (FactorPale da 1) no se limita.
    /// </summary>
    local procedure CantidadAReponer(var prm_Contenido: Record "Contenido Ubicacion SGA") cantidad: Decimal
    var
        factorPale: Decimal;
    begin
        cantidad := prm_Contenido."Cantidad Disponible";
        factorPale := cUM.FactorPale(prm_Contenido."No. Producto");
        if (factorPale > 1) and (cantidad > factorPale) then
            cantidad := factorPale;
    end;

    /// <summary>
    /// Después de sacar de prm_Ubicacion (la ficha ya leída por quien saca): si es de picking y
    /// se ha quedado a cero del producto, planifica traerlo de almacenamiento, a la misma
    /// ubicación si la sigue admitiendo. Una línea a cero que sigue existiendo (porque aún tenía
    /// reserva) cuenta como vacía.
    /// </summary>
    procedure ReubicarSiSeVacia(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20])
    var
        rContenido: Record "Contenido Ubicacion SGA";
    begin
        if prm_Ubicacion."Tipo Ubicacion" <> prm_Ubicacion."Tipo Ubicacion"::Picking then
            exit;

        rContenido.FiltrarUbicacion(prm_Ubicacion."Cod. Almacen", prm_Ubicacion."Cod. Bin");
        rContenido.SetRange("No. Producto", prm_Producto);
        rContenido.SetFilter("Cantidad Base", '>%1', 0);
        if not rContenido.IsEmpty() then
            exit;

        if Planificar(prm_Ubicacion."Cod. Almacen", prm_Producto, prm_Ubicacion."Cod. Bin") then;
    end;

    /// <summary>
    /// Planifica la reubicación de un producto si la necesita (ver el resumen del codeunit) y
    /// hay adónde llevarla. prm_Preferida es la ubicación de picking que se acaba de quedar a
    /// cero: se repone aunque el producto siga en otra de picking, se usa como destino si la
    /// admite y solo se descarta si ya hay una reubicación pendiente hacia ella. Sin
    /// prm_Preferida (proceso periódico), solo si el producto no tiene nada en picking ni
    /// reubicación pendiente. Devuelve true si la ha planificado.
    /// </summary>
    local procedure Planificar(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Preferida: Code[20]): Boolean
    var
        rContenido: Record "Contenido Ubicacion SGA";
        rLineaPicking: Record "Linea Orden Picking SGA";
        destino: Code[20];
        cantidad: Decimal;
        motivo: Text;
    begin
        // Sin prm_Preferida, PlanificarAlmacen ya ha descartado lo que tiene algo en picking.
        if rLineaPicking.HayReposicionPendiente(prm_Almacen, prm_Preferida, prm_Producto, false) then
            exit(false);
        if not BuscarOrigen(prm_Almacen, prm_Producto, rContenido) then
            exit(false);

        cantidad := CantidadAReponer(rContenido);

        if prm_Preferida <> '' then
            if cUbicaciones.AdmiteEnPicking(prm_Almacen, prm_Preferida, prm_Producto, rContenido."No. Lote", cantidad) then
                destino := prm_Preferida;
        if destino = '' then
            destino := cUbicaciones.ProponerEnPicking(prm_Almacen, prm_Producto, rContenido."No. Lote", rContenido."Cod. Unidad Medida", cantidad, motivo);
        if destino = '' then
            exit(false);
        // Si va a otra ubicación que la vaciada, tampoco se duplica la que ya va hacia allí.
        if (destino <> prm_Preferida) and (prm_Preferida <> '') then
            if rLineaPicking.HayReposicionPendiente(prm_Almacen, destino, prm_Producto, false) then
                exit(false);

        cPicking.AnadirReubicacion(rContenido, cantidad, destino);
        exit(true);
    end;

    /// <summary>
    /// El contenido de almacenamiento que se trae: el primero con algo disponible en el orden
    /// de la estrategia de picking de la configuración (la pasada 1 del picking).
    /// </summary>
    local procedure BuscarOrigen(prm_Almacen: Code[10]; prm_Producto: Code[20]; var prm_Contenido: Record "Contenido Ubicacion SGA"): Boolean
    var
        tramo: Integer;
    begin
        // La configuración se lee una vez por instancia.
        if not ConfigLeida then begin
            Config.ObtenerConfig();
            ConfigLeida := true;
        end;
        prm_Contenido.FiltrarDisponible(prm_Almacen, prm_Producto);
        // El primero que se pueda coger: no de una ubicación o zona bloqueada. Una reubicación
        // puede salir de la ubicación de ajustes.
        for tramo := 1 to 2 do
            if cPicking.BuscarEnPasada(prm_Contenido, 1, Config."Estrategia Picking", tramo) then
                repeat
                    if prm_Contenido.SePuedeCoger('', Utilizables) then
                        exit(true);
                until prm_Contenido.Next() = 0;
        exit(false);
    end;

    var
        Config: Record "Config. SGA";
        // Una instancia para todo el proceso, con lo ya leído: productos, unidades y ubicaciones.
        cUM: Codeunit "Unidades Producto SGA";
        cUbicaciones: Codeunit "Gestion Ubicaciones SGA";
        cPicking: Codeunit "Gestion Picking SGA";
        Utilizables: Dictionary of [Text, Boolean];
        ConfigLeida: Boolean;
}
