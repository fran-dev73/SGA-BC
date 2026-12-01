namespace AntonioNadal.SGA;

using Microsoft.Foundation.UOM;
using Microsoft.Inventory.Item;
using System.Text;
using System.Utilities;

/// <summary>
/// Codeunit Gestion Ubicaciones SGA (ID 51101).
/// Se ocupa de los huecos (tabla "Ubicacion SGA", la única de ubicaciones de SGA):
///   - Alta, generación en masa, borrado, recálculo de estados, formato del código
///     pasillo-estantería-altura (componerlo y trocearlo), cambios en bloque y recuentos por
///     estado.
///   - Motor de propuesta: en qué hueco dejar un producto (primero almacenamiento, luego
///     picking), por qué no hay hueco y la ubicación guiada de un desglose.
/// </summary>
codeunit 51101 "Gestion Ubicaciones SGA"
{
    Access = Public;

    /// <summary>
    /// Recalcula el estado y el porcentaje de ocupación de las ubicaciones del almacén, o solo
    /// de una zona si prm_Zona no va en blanco. Devuelve cuántas filas ha actualizado.
    /// </summary>
    procedure RecalcularEstados(prm_Almacen: Code[10]; prm_Zona: Code[10]) actualizadas: Integer
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        estadoAnterior: Enum "Estado Ubicacion SGA";
        ocupacionAnterior: Decimal;
    begin
        if prm_Almacen <> '' then
            rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        if prm_Zona <> '' then
            rUbicacionSGA.SetRange("Cod. Zona SGA", prm_Zona);

        if not rUbicacionSGA.FindSet() then
            exit(0);

        repeat
            estadoAnterior := rUbicacionSGA."Estado SGA";
            ocupacionAnterior := rUbicacionSGA."% Ocupacion";

            rUbicacionSGA.RecalcularOcupacion(cUM, ZonasBloqueadas);

            if (estadoAnterior <> rUbicacionSGA."Estado SGA") or (ocupacionAnterior <> rUbicacionSGA."% Ocupacion") then begin
                rUbicacionSGA.Modify();
                actualizadas += 1;
            end;
        until rUbicacionSGA.Next() = 0;
    end;

    /// <summary>
    /// Cambio en bloque de los datos de gestión de las ubicaciones de la selección (con sus
    /// filtros y marcas). Solo se toca lo marcado con prm_Cambiar*, con el valor de la plantilla,
    /// validado como en la ficha. Devuelve cuántas ubicaciones ha cambiado.
    /// Las que tienen contenido se saltan: su configuración solo se cambia vacías (TestVacia de
    /// la tabla). Cuántas se saltan sale en prm_Omitidas y las primeras (hasta 5) en prm_Ejemplos.
    /// </summary>
    procedure AplicarCambiosUbicaciones(var prm_Seleccion: Record "Ubicacion SGA"; var TempPlantilla: Record "Ubicacion SGA" temporary; prm_CambiarCapacidad: Boolean; prm_CambiarControlCapacidad: Boolean; prm_CambiarMezcla: Boolean; prm_CambiarTipo: Boolean; prm_CambiarZona: Boolean; var prm_Omitidas: Integer; var prm_Ejemplos: Text) hechas: Integer
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        NadaQueCambiarErr: Label 'No ha marcado nada que cambiar.';
    begin
        if not (prm_CambiarCapacidad or prm_CambiarControlCapacidad or prm_CambiarMezcla or prm_CambiarTipo or prm_CambiarZona) then
            Error(NadaQueCambiarErr);

        prm_Omitidas := 0;
        prm_Ejemplos := '';
        // Copy y no CopyFilters: la selección de la lista viaja en marcas.
        rUbicacionSGA.Copy(prm_Seleccion);
        // Vacía: sin líneas de contenido, contadas en la misma lectura.
        rUbicacionSGA.SetAutoCalcFields("Lineas Contenido");
        if not rUbicacionSGA.FindSet(true) then
            exit(0);

        repeat
            if rUbicacionSGA."Lineas Contenido" = 0 then begin
                if prm_CambiarMezcla then
                    rUbicacionSGA.Validate("Permite Mezcla Producto", TempPlantilla."Permite Mezcla Producto");
                if prm_CambiarCapacidad then
                    rUbicacionSGA.Validate("Capacidad Uds.", TempPlantilla."Capacidad Uds.");
                if prm_CambiarControlCapacidad then
                    rUbicacionSGA.Validate("Control Capacidad", TempPlantilla."Control Capacidad");
                if prm_CambiarTipo then
                    rUbicacionSGA.Validate("Tipo Ubicacion", TempPlantilla."Tipo Ubicacion");
                if prm_CambiarZona then
                    // Con Validate hereda de la zona la secuencia si aún no la tiene.
                    rUbicacionSGA.Validate("Cod. Zona SGA", TempPlantilla."Cod. Zona SGA");
                // La ocupación la recalcula la validación de "Capacidad Uds."; vacía, nada más la cambia.
                rUbicacionSGA.Modify(true);
                hechas += 1;
            end else begin
                prm_Omitidas += 1;
                AnadirEjemplo(prm_Ejemplos, prm_Omitidas, rUbicacionSGA."Cod. Bin");
            end;
        until rUbicacionSGA.Next() = 0;
    end;

    /// <summary>
    /// Cuántas ubicaciones de la selección (con sus filtros y marcas) tienen contenido. Son las
    /// que un cambio en bloque se salta.
    /// </summary>
    procedure ContarConContenido(var prm_Seleccion: Record "Ubicacion SGA") conContenido: Integer
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        rUbicacionSGA.Copy(prm_Seleccion);
        rUbicacionSGA.SetLoadFields("Cod. Almacen", "Cod. Bin");
        rUbicacionSGA.SetAutoCalcFields("Lineas Contenido");
        if rUbicacionSGA.FindSet() then
            repeat
                if rUbicacionSGA."Lineas Contenido" > 0 then
                    conContenido += 1;
            until rUbicacionSGA.Next() = 0;
    end;

    /// <summary>
    /// Resumen de ocupación de un almacén, o de las zonas del filtro prm_FiltroZona (filtro de
    /// BC) si no va en blanco: cuántas ubicaciones tiene y cuántas están vacías, llenas o
    /// bloqueadas (ella o su zona: el estado ya lo recoge).
    /// </summary>
    procedure ResumenUbicaciones(prm_Almacen: Code[10]; prm_FiltroZona: Text): Text
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        total: Integer;
        vacias: Integer;
        llenas: Integer;
        bloqueadas: Integer;
    begin
        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        if prm_FiltroZona <> '' then
            rUbicacionSGA.SetFilter("Cod. Zona SGA", prm_FiltroZona);
        total := rUbicacionSGA.Count();
        rUbicacionSGA.SetRange("Estado SGA", rUbicacionSGA."Estado SGA"::Vacia);
        vacias := rUbicacionSGA.Count();
        rUbicacionSGA.SetRange("Estado SGA", rUbicacionSGA."Estado SGA"::Llena);
        llenas := rUbicacionSGA.Count();
        rUbicacionSGA.SetRange("Estado SGA", rUbicacionSGA."Estado SGA"::Bloqueada);
        bloqueadas := rUbicacionSGA.Count();

        exit(TextoResumen(total, vacias, llenas, bloqueadas));
    end;

    /// <summary>
    /// El texto de ResumenUbicaciones con las cuentas ya hechas: el mapa 3D las cuenta mientras
    /// lee las ubicaciones, sin volver a la base de datos.
    /// </summary>
    procedure TextoResumen(prm_Total: Integer; prm_Vacias: Integer; prm_Llenas: Integer; prm_Bloqueadas: Integer): Text
    var
        ResumenLbl: Label '%1 ubicaciones: %2 vacías, %3 llenas, %4 bloqueadas.', Comment = '%1 = total, %2 = vacías, %3 = llenas, %4 = bloqueadas';
    begin
        exit(StrSubstNo(ResumenLbl, prm_Total, prm_Vacias, prm_Llenas, prm_Bloqueadas));
    end;

    /// <summary>
    /// Borra todas las ubicaciones del almacén, para montarlo de nuevo con GenerarUbicaciones.
    /// Se llama con el almacén ya vacío en SGA (Inicializar de Cod. "Gestion Contenido SGA"):
    /// una ubicación con contenido no se deja borrar (OnDelete de la tabla) y entonces no se
    /// borra ninguna. Quita también la ubicación de ajustes de la configuración si era de este
    /// almacén. Devuelve cuántas ubicaciones ha borrado.
    /// </summary>
    procedure EliminarUbicaciones(prm_Almacen: Code[10]) eliminadas: Integer
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        rConfig: Record "Config. SGA";
        AlmacenObligatorioErr: Label 'Indique el almacén.';
    begin
        if prm_Almacen = '' then
            Error(AlmacenObligatorioErr);

        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        eliminadas := rUbicacionSGA.Count();
        rUbicacionSGA.DeleteAll(true);

        if rConfig.Get() and (rConfig."Almacen por Defecto" = prm_Almacen) and (rConfig."Ubic. Ajustes" <> '') then begin
            rConfig."Ubic. Ajustes" := '';
            rConfig.Modify();
        end;
    end;


    /// <summary>
    /// Genera ubicaciones en masa (Rep. "Generar Ubicaciones SGA") recorriendo los rangos de
    /// pasillo, estantería y altura, con las alturas que da AlturasDelRango (00, 10, 20…).
    /// Comprueba los rangos y la zona, pide confirmación con cuántas se revisan y dice al final
    /// cuántas ha creado, cuántas ya existían y cuántas posiciones de un fondo de pasillo (que no
    /// tiene alturas) se han saltado. Es idempotente: lo que ya existe no se toca, así que se
    /// puede reejecutar para ampliar. Nacen de un solo producto, como un hueco de palé: las
    /// estanterías de picking con varias referencias se marcan después.
    /// </summary>
    procedure GenerarUbicaciones(prm_Almacen: Code[10]; prm_PasilloDesde: Integer; prm_PasilloHasta: Integer; prm_EstanteriaDesde: Integer; prm_EstanteriaHasta: Integer; prm_AlturaDesde: Integer; prm_AlturaHasta: Integer; prm_Zona: Code[10]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Capacidad: Decimal)
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        rZona: Record "Zona SGA";
        cConfirmMgt: Codeunit "Confirm Management";
        alturas: List of [Integer];
        pasillo: Integer;
        estanteria: Integer;
        altura: Integer;
        combinaciones: Integer;
        creadas: Integer;
        enFondo: Integer;
        codBin: Code[20];
        fondo: Code[20];
        listaAlturas: Text;
        resultado: Text;
        AlmacenObligatorioErr: Label 'Indique el almacén.';
        RangoErr: Label 'El %1 desde (%2) no puede ser mayor que el hasta (%3).', Comment = '%1 = pasillo, estantería o altura, %2 = desde, %3 = hasta';
        PasilloLbl: Label 'pasillo';
        EstanteriaLbl: Label 'estantería';
        AlturaLbl: Label 'altura';
        ConfirmarGenerarQst: Label 'Se van a revisar %1 ubicaciones del almacén %2 (alturas %3), y se crearán las que falten. ¿Desea continuar?', Comment = '%1 = nº de combinaciones, %2 = almacén, %3 = lista de alturas';
        EnZonaQst: Label ' Las nuevas nacen en la zona %1; las que ya existen conservan la suya.', Comment = '%1 = zona';
        CreadasMsg: Label 'Proceso terminado. Se han creado %1 ubicaciones.', Comment = '%1 = nº creadas';
        YaExistianMsg: Label '%1 ya existían y no se han tocado.', Comment = '%1 = nº que ya existían';
        EnFondoMsg: Label '%1 son posiciones de un fondo de pasillo, que no tiene alturas, y no se han creado.', Comment = '%1 = nº de posiciones saltadas';
    begin
        if prm_Almacen = '' then
            Error(AlmacenObligatorioErr);
        if prm_PasilloDesde > prm_PasilloHasta then
            Error(RangoErr, PasilloLbl, prm_PasilloDesde, prm_PasilloHasta);
        if prm_EstanteriaDesde > prm_EstanteriaHasta then
            Error(RangoErr, EstanteriaLbl, prm_EstanteriaDesde, prm_EstanteriaHasta);
        if prm_AlturaDesde > prm_AlturaHasta then
            Error(RangoErr, AlturaLbl, prm_AlturaDesde, prm_AlturaHasta);
        // La zona se guarda entre ejecuciones del informe: puede venir de otro almacén.
        if prm_Zona <> '' then
            rZona.Get(prm_Almacen, prm_Zona);
        rZona.ComprobarAdmiteUbicaciones(prm_Almacen, prm_Zona);

        // Las alturas se enseñan antes de generar: la página guarda los valores de la última vez
        // y un desde antiguo no se ve.
        alturas := AlturasDelRango(prm_AlturaDesde, prm_AlturaHasta);
        foreach altura in alturas do begin
            if listaAlturas <> '' then
                listaAlturas += ', ';
            listaAlturas += ConCeros(altura, 2);
        end;
        combinaciones := (prm_PasilloHasta - prm_PasilloDesde + 1) * (prm_EstanteriaHasta - prm_EstanteriaDesde + 1) * alturas.Count();
        resultado := StrSubstNo(ConfirmarGenerarQst, combinaciones, prm_Almacen, listaAlturas);
        if prm_Zona <> '' then
            resultado += StrSubstNo(EnZonaQst, prm_Zona);
        if GuiAllowed() then
            if not cConfirmMgt.GetResponseOrDefault(resultado, false) then
                exit;

        for pasillo := prm_PasilloDesde to prm_PasilloHasta do
            for estanteria := prm_EstanteriaDesde to prm_EstanteriaHasta do begin
                // El fondo se busca una vez por posición, no por altura.
                fondo := FondoDePosicion(prm_Almacen, pasillo, estanteria);
                foreach altura in alturas do begin
                    codBin := ComponerCodigoUbicacion(pasillo, estanteria, altura);
                    // La posición de un fondo de pasillo no tiene alturas: se salta.
                    if (fondo <> '') and (fondo <> codBin) then
                        enFondo += 1
                    else
                        if not rUbicacionSGA.Get(prm_Almacen, codBin) then begin
                            rUbicacionSGA.Init();
                            rUbicacionSGA."Cod. Almacen" := prm_Almacen;
                            rUbicacionSGA."Cod. Bin" := codBin;
                            rUbicacionSGA.Descripcion := codBin;
                            rUbicacionSGA."Secuencia Picking" := SecuenciaDesde(pasillo, estanteria, altura);
                            rUbicacionSGA."Cod. Zona SGA" := prm_Zona;
                            rUbicacionSGA."Tipo Ubicacion" := prm_Tipo;
                            rUbicacionSGA."Capacidad Uds." := prm_Capacidad;
                            rUbicacionSGA.Insert();
                            creadas += 1;
                        end;
                end;
            end;

        if not GuiAllowed() then
            exit;
        resultado := StrSubstNo(CreadasMsg, creadas);
        if combinaciones - creadas - enFondo > 0 then
            resultado += ' ' + StrSubstNo(YaExistianMsg, combinaciones - creadas - enFondo);
        if enFondo > 0 then
            resultado += ' ' + StrSubstNo(EnFondoMsg, enFondo);
        Message(resultado);
    end;

    /// <summary>
    /// Al dar de alta una ubicación a mano (OnInsert de la tabla): no puede caer en la posición
    /// de un fondo de pasillo; sin descripción toma el código, y sin secuencia de picking, la de
    /// su código pasillo-estantería-altura.
    /// </summary>
    procedure CompletarAlta(var prm_Ubicacion: Record "Ubicacion SGA")
    var
        pasillo: Integer;
        estanteria: Integer;
        altura: Integer;
        fondo: Code[20];
        PosicionDeFondoErr: Label 'No se puede crear la ubicación %1: su posición es la del fondo de pasillo %2, que no tiene alturas.', Comment = '%1 = ubicación nueva, %2 = fondo de pasillo';
    begin
        fondo := FondoEnPosicion(prm_Ubicacion."Cod. Almacen", prm_Ubicacion."Cod. Bin");
        if fondo <> '' then
            Error(PosicionDeFondoErr, prm_Ubicacion."Cod. Bin", fondo);
        if prm_Ubicacion.Descripcion = '' then
            prm_Ubicacion.Descripcion := prm_Ubicacion."Cod. Bin";
        if prm_Ubicacion."Secuencia Picking" = 0 then
            if TrocearCodigo(prm_Ubicacion."Cod. Bin", pasillo, estanteria, altura) then
                prm_Ubicacion."Secuencia Picking" := SecuenciaDesde(pasillo, estanteria, altura);
    end;

    /// <summary>
    /// Alturas que se numeran en cada estantería: de 10 en 10 desde prm_Desde sin pasar de
    /// prm_Hasta (de 00 a 30: 00, 10, 20 y 30).
    /// </summary>
    local procedure AlturasDelRango(prm_Desde: Integer; prm_Hasta: Integer) alturas: List of [Integer]
    var
        altura: Integer;
    begin
        altura := prm_Desde;
        while altura <= prm_Hasta do begin
            alturas.Add(altura);
            altura += 10;
        end;
    end;

    /// <summary>
    /// Compone el código de ubicación con el formato pasillo-estantería-altura (101-15-03): el
    /// pasillo a tres dígitos y la estantería y la altura a dos, con ceros a la izquierda. Es el
    /// único sitio que conoce el formato al componerlo; TrocearCodigo hace lo contrario.
    /// </summary>
    procedure ComponerCodigoUbicacion(prm_Pasillo: Integer; prm_Estanteria: Integer; prm_Altura: Integer): Code[20]
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        exit(CopyStr(ConCeros(prm_Pasillo, 3) + '-' + ConCeros(prm_Estanteria, 2) + '-' + ConCeros(prm_Altura, 2),
                     1, MaxStrLen(rUbicacionSGA."Cod. Bin")));
    end;

    /// <summary>
    /// Parte un código pasillo-estantería-altura (p. ej. 101-05-02). Devuelve false si el código
    /// no sigue el formato (tres partes numéricas de tres, dos y dos dígitos), para que el
    /// llamante lo descarte en lugar de colocarlo en una posición falsa.
    /// </summary>
    procedure TrocearCodigo(prm_Codigo: Code[20]; var prm_Pasillo: Integer; var prm_Estanteria: Integer; var prm_Altura: Integer): Boolean
    var
        partes: List of [Text];
        texto: Text;
    begin
        texto := prm_Codigo;
        partes := texto.Split('-');
        if partes.Count() <> 3 then
            exit(false);

        exit(LeerParte(partes.Get(1), 3, prm_Pasillo) and
             LeerParte(partes.Get(2), 2, prm_Estanteria) and
             LeerParte(partes.Get(3), 2, prm_Altura));
    end;

    /// <summary>
    /// Para marcar una ubicación como fondo de pasillo: su código tiene que ser
    /// pasillo-estantería-altura (para dibujarla en el mapa y saber cuál es su posición) y en
    /// esa posición no puede haber otra ubicación, porque un fondo no tiene alturas.
    /// </summary>
    procedure ComprobarPuedeSerFondo(prm_Almacen: Code[10]; prm_Bin: Code[20])
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        filtro: Text;
        FondoSinFormatoErr: Label 'Para ser fondo de pasillo, el código de la ubicación %1 tiene que ser pasillo-estantería-altura (por ejemplo 101-31-01).', Comment = '%1 = ubicación';
        FondoConAlturasErr: Label 'La posición de %1 ya tiene otra ubicación (%2). Un fondo de pasillo no tiene alturas: bórrela antes de marcarlo.', Comment = '%1 = ubicación, %2 = otra ubicación de la misma posición';
    begin
        if not FiltroOtrasDePosicion(prm_Bin, filtro) then
            Error(FondoSinFormatoErr, prm_Bin);
        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        rUbicacionSGA.SetFilter("Cod. Bin", filtro);
        rUbicacionSGA.SetLoadFields("Cod. Bin");
        if rUbicacionSGA.FindFirst() then
            Error(FondoConAlturasErr, prm_Bin, rUbicacionSGA."Cod. Bin");
    end;

    /// <summary>
    /// El fondo de pasillo que ocupa la posición (pasillo y estantería) del código prm_Bin, sin
    /// contar el propio prm_Bin. En blanco si no hay o si el código no sigue el formato.
    /// </summary>
    local procedure FondoEnPosicion(prm_Almacen: Code[10]; prm_Bin: Code[20]) fondo: Code[20]
    var
        pasillo: Integer;
        estanteria: Integer;
        altura: Integer;
    begin
        if not TrocearCodigo(prm_Bin, pasillo, estanteria, altura) then
            exit('');
        fondo := FondoDePosicion(prm_Almacen, pasillo, estanteria);
        if fondo = prm_Bin then
            exit('');
    end;

    /// <summary>
    /// El fondo de pasillo de la posición (pasillo y estantería), en blanco si no hay. Hay uno
    /// como mucho: un fondo no comparte posición con ninguna otra ubicación.
    /// </summary>
    local procedure FondoDePosicion(prm_Almacen: Code[10]; prm_Pasillo: Integer; prm_Estanteria: Integer): Code[20]
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        rUbicacionSGA.SetRange(Fondo, true);
        rUbicacionSGA.SetFilter("Cod. Bin", ConCeros(prm_Pasillo, 3) + '-' + ConCeros(prm_Estanteria, 2) + '-*');
        rUbicacionSGA.SetLoadFields("Cod. Bin");
        if rUbicacionSGA.FindFirst() then
            exit(rUbicacionSGA."Cod. Bin");
        exit('');
    end;

    /// <summary>
    /// Filtro de las demás ubicaciones de la misma posición que prm_Bin (101-31-* menos ella).
    /// False si el código no es pasillo-estantería-altura. El código validado solo lleva cifras
    /// y guiones, así que no trae caracteres de filtro.
    /// </summary>
    local procedure FiltroOtrasDePosicion(prm_Bin: Code[20]; var prm_Filtro: Text): Boolean
    var
        pasillo: Integer;
        estanteria: Integer;
        altura: Integer;
    begin
        if not TrocearCodigo(prm_Bin, pasillo, estanteria, altura) then
            exit(false);
        prm_Filtro := ConCeros(pasillo, 3) + '-' + ConCeros(estanteria, 2) + '-*&<>' + prm_Bin;
        exit(true);
    end;

    /// <summary>
    /// Error si el código no es pasillo-estantería-altura con los rangos de Generar ubicaciones:
    /// pasillo de 001 a 999, estantería de 01 a 99 y altura de 00 a 99.
    /// </summary>
    procedure ComprobarCodigoUbicacion(prm_Codigo: Code[20])
    var
        motivo: Text;
    begin
        if not CodigoUbicacionValido(prm_Codigo, motivo) then
            Error(motivo);
    end;

    /// <summary>
    /// La regla de ComprobarCodigoUbicacion sin dar error, para quien avisa de otra forma (la
    /// PDA): devuelve si el código tiene el formato y, si no, en prm_Motivo el texto del aviso.
    /// </summary>
    procedure CodigoUbicacionValido(prm_Codigo: Code[20]; var prm_Motivo: Text): Boolean
    var
        pasillo: Integer;
        estanteria: Integer;
        altura: Integer;
        CodigoUbicacionErr: Label 'El código %1 no es válido. Tiene que ser pasillo-estantería-altura: pasillo de 001 a 999, estantería de 01 a 99 y altura de 00 a 99 (por ejemplo 101-15-10).', Comment = '%1 = código tecleado';
    begin
        prm_Motivo := '';
        if TrocearCodigo(prm_Codigo, pasillo, estanteria, altura) then
            if (pasillo >= 1) and (estanteria >= 1) then
                exit(true);
        prm_Motivo := StrSubstNo(CodigoUbicacionErr, prm_Codigo);
        exit(false);
    end;

    /// <summary>
    /// Una parte del código: exactamente prm_Digitos cifras.
    /// </summary>
    local procedure LeerParte(prm_Parte: Text; prm_Digitos: Integer; var prm_Valor: Integer): Boolean
    begin
        if StrLen(prm_Parte) <> prm_Digitos then
            exit(false);
        if DelChr(prm_Parte, '=', '0123456789') <> '' then
            exit(false);
        exit(Evaluate(prm_Valor, prm_Parte));
    end;

    /// <summary>
    /// Formatea un entero a prm_Digitos cifras con ceros a la izquierda, con el formato
    /// estándar de la plataforma (Integer,N con Filler Character 0).
    /// </summary>
    procedure ConCeros(prm_Valor: Integer; prm_Digitos: Integer): Text
    var
        FormatoCerosTok: Label '<Integer,%1><Filler Character,0>', Locked = true, Comment = '%1 = nº de cifras';
    begin
        exit(Format(prm_Valor, 0, StrSubstNo(FormatoCerosTok, prm_Digitos)));
    end;

    /// <summary>
    /// Añade un código a la lista de ejemplos de un aviso, separados por coma, hasta 5: prm_Cuantas
    /// es cuántas van ya contando esta.
    /// </summary>
    local procedure AnadirEjemplo(var prm_Ejemplos: Text; prm_Cuantas: Integer; prm_Codigo: Code[20])
    begin
        if prm_Cuantas > 5 then
            exit;
        if prm_Ejemplos <> '' then
            prm_Ejemplos += ', ';
        prm_Ejemplos += prm_Codigo;
    end;

    /// <summary>
    /// Orden de recorrido físico: primero el pasillo, luego la estantería y luego la altura.
    /// </summary>
    local procedure SecuenciaDesde(prm_Pasillo: Integer; prm_Estanteria: Integer; prm_Altura: Integer): Integer
    begin
        exit(prm_Pasillo * 10000 + prm_Estanteria * 100 + prm_Altura);
    end;

    /// <summary>
    /// Única puerta para proponer en qué ubicación dejar un producto. Busca primero en las de
    /// almacenamiento y, si ninguna sirve, en las de picking; dentro de cada tipo, con la
    /// estrategia que elige quien llama (normalmente la que diga "Config. SGA" para su caso).
    /// Las ubicaciones sin tipo no se proponen. Devuelve '' si no hay ninguna que lo admita.
    ///
    /// En prm_Motivo sale el porqué: con hueco, el tipo y si le mandan a la casa del producto, a
    /// consolidar o a un hueco libre; sin hueco, la causa y qué hacer (ExplicarSinHuecoLote).
    ///
    /// prm_Excluidas es un filtro de AL ya montado sobre "Cod. Bin" (por ejemplo
    /// '&lt;&gt;101-01-01&amp;&lt;&gt;101-02-01', ver AnadirExclusion). Sirve para dos cosas: que el
    /// operario pueda pedir "otra ubicación" descartando la que se le acaba de ofrecer, y que al
    /// proponer en bloque no se asigne el mismo hueco vacío a dos cosas distintas.
    /// </summary>
    procedure ProponerUbicacionCon(prm_Estrategia: Enum "Estrategia Ubicacion SGA"; prm_Excluidas: Text; prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_UM: Code[10]; prm_Cantidad: Decimal; var prm_Motivo: Text): Code[20]
    var
        codigo: Code[20];
        entrada: Decimal;
        SinHuecoVacioTxt: Label 'No queda ningún hueco vacío que admita %1. La estrategia de esta entrada ("Solo hueco vacío") no usa huecos a medias: libere un hueco o cambie la estrategia en la configuración.', Comment = '%1 = producto';
        SoloEnSusZonasTxt: Label 'Solo se busca en sus zonas reservadas: %1.', Comment = '%1 = zonas';
        SinUbicacionFijaTxt: Label '%1 no tiene ubicación fija con sitio ("Producto fijo" en la ubicación). La estrategia de esta entrada ("Solo ubicación fija") no busca en otras.', Comment = '%1 = producto';
    begin
        prm_Motivo := '';
        // Lo que ocupa la cantidad, en palés, depende solo del producto: se calcula una vez y
        // no en cada ubicación que se mira.
        entrada := cUM.EnPales(prm_Producto, cUM.EnBase(prm_Producto, prm_UM, prm_Cantidad));
        PickingCompleto := PickingDelProductoCompleto(prm_Almacen, prm_Producto);

        codigo := ProponerPorTipos(prm_Estrategia, prm_Excluidas, prm_Almacen, prm_Producto, prm_Lote, entrada, prm_Motivo);
        prm_Motivo := MotivoConZona(prm_Almacen, prm_Producto, codigo, prm_Motivo);

        // Sin hueco, el porqué depende de la estrategia: las que solo miran una clase de hueco
        // dicen eso, no el recuento general (que contaría como válidos huecos que no buscan).
        if codigo = '' then
            case prm_Estrategia of
                prm_Estrategia::"Solo Hueco Vacio":
                    begin
                        prm_Motivo := StrSubstNo(SinHuecoVacioTxt, prm_Producto);
                        CargarZonasProducto(prm_Almacen, prm_Producto);
                        if ZonasProducto.Count() > 0 then
                            prm_Motivo += ' ' + StrSubstNo(SoloEnSusZonasTxt, TextoZonasProducto());
                    end;
                prm_Estrategia::"Solo Ubicacion Fija":
                    prm_Motivo := StrSubstNo(SinUbicacionFijaTxt, prm_Producto);
                else
                    prm_Motivo := ExplicarSinHuecoLote(prm_Almacen, prm_Producto, prm_Lote, prm_UM, prm_Cantidad, false);
            end;

        exit(codigo);
    end;

    /// <summary>
    /// La búsqueda por tipos de ProponerUbicacionCon: un tipo y, si no hay hueco, el otro, en el
    /// orden de TipoPorOrden (almacenamiento primero, o picking con FijarPickingPrimero); o solo
    /// picking con ProponerEnPicking. Con FijarFondosAlFinal, todo eso primero sin los fondos de
    /// pasillo y, si no hay hueco, solo en ellos (PasadasFondo). Sin hueco devuelve '' sin explicar
    /// el porqué.
    /// </summary>
    local procedure ProponerPorTipos(prm_Estrategia: Enum "Estrategia Ubicacion SGA"; prm_Excluidas: Text; prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; entrada: Decimal; var prm_Motivo: Text) codigo: Code[20]
    var
        pasada: Integer;
        PrimerTipoTxt: Label '%1. %2', Comment = '%1 = tipo de ubicación, %2 = por qué ese hueco';
        SegundoTipoTxt: Label '%1: no queda sitio en %2. %3', Comment = '%1 = tipo de ubicación elegido, %2 = tipo en el que no quedaba sitio, %3 = por qué ese hueco';
    begin
        for pasada := 1 to PasadasFondo() do begin
            SoloFondos := pasada = 2;
            if TipoForzado <> TipoForzado::" " then
                codigo := ProponerDeTipo(TipoForzado, prm_Estrategia, prm_Excluidas, prm_Almacen, prm_Producto, prm_Lote, entrada, prm_Motivo)
            else begin
                codigo := ProponerDeTipo(TipoPorOrden(1), prm_Estrategia, prm_Excluidas, prm_Almacen, prm_Producto, prm_Lote, entrada, prm_Motivo);
                if codigo <> '' then
                    prm_Motivo := StrSubstNo(PrimerTipoTxt, TipoPorOrden(1), prm_Motivo)
                else begin
                    codigo := ProponerDeTipo(TipoPorOrden(2), prm_Estrategia, prm_Excluidas, prm_Almacen, prm_Producto, prm_Lote, entrada, prm_Motivo);
                    if codigo <> '' then
                        prm_Motivo := StrSubstNo(SegundoTipoTxt, TipoPorOrden(2), LowerCase(Format(TipoPorOrden(1))), prm_Motivo);
                end;
            end;
            if codigo <> '' then begin
                SoloFondos := false;
                exit;
            end;
        end;
        SoloFondos := false;
    end;

    /// <summary>
    /// Con true, las propuestas de esta instancia dejan los fondos de pasillo para el final: se
    /// busca primero en todas las demás ubicaciones y solo si ninguna sirve en los fondos (carga
    /// inicial). Lo aplica FiltrarCandidatas con SoloFondos, en cada pasada de PasadasFondo.
    /// </summary>
    procedure FijarFondosAlFinal(prm_FondosAlFinal: Boolean)
    begin
        FondosAlFinal := prm_FondosAlFinal;
    end;

    /// <summary>
    /// Cuántas pasadas hace una búsqueda: 2 con FijarFondosAlFinal (sin fondos y luego solo
    /// fondos, según SoloFondos), 1 si no (todas las ubicaciones).
    /// </summary>
    local procedure PasadasFondo(): Integer
    begin
        if FondosAlFinal then
            exit(2);
        exit(1);
    end;

    /// <summary>
    /// Con true, las propuestas de esta instancia buscan primero en picking y luego en
    /// almacenamiento (carga inicial: llenar antes los huecos de picking). prm_MaxPickingProducto
    /// limita cuántas ubicaciones de picking puede ocupar cada producto, para que picking no se
    /// llene de palés de uno solo: alcanzado el límite, solo se le propone picking donde ya está
    /// o en sus huecos reservados, y lo demás va a almacenamiento. 0, sin límite. Se fija antes
    /// de la primera propuesta y dura lo que la instancia.
    /// </summary>
    procedure FijarPickingPrimero(prm_PickingPrimero: Boolean; prm_MaxPickingProducto: Integer)
    begin
        PickingPrimero := prm_PickingPrimero;
        MaxPickingProducto := prm_MaxPickingProducto;
    end;

    /// <summary>
    /// Si el producto ya ocupa en el almacén tantas ubicaciones de picking como permite
    /// FijarPickingPrimero. Se calcula una vez por propuesta, no por hueco mirado.
    /// </summary>
    local procedure PickingDelProductoCompleto(prm_Almacen: Code[10]; prm_Producto: Code[20]): Boolean
    var
        rContenido: Record "Contenido Ubicacion SGA";
        huecos: List of [Code[20]];
    begin
        if MaxPickingProducto <= 0 then
            exit(false);
        rContenido.SetRange("Cod. Almacen", prm_Almacen);
        rContenido.SetRange("No. Producto", prm_Producto);
        rContenido.SetRange("Tipo Ubicacion", rContenido."Tipo Ubicacion"::Picking);
        rContenido.SetLoadFields("Cod. Bin");
        if rContenido.FindSet() then
            repeat
                if not huecos.Contains(rContenido."Cod. Bin") then
                    huecos.Add(rContenido."Cod. Bin");
            until rContenido.Next() = 0;
        exit(huecos.Count() >= MaxPickingProducto);
    end;

    /// <summary>
    /// Si el producto ya está en la ubicación: con el picking del producto completo, es la única
    /// ubicación de picking (aparte de las reservadas) que se le puede proponer.
    /// </summary>
    local procedure ProductoEnUbicacion(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]): Boolean
    var
        rContenido: Record "Contenido Ubicacion SGA";
    begin
        rContenido.FiltrarUbicacion(prm_Ubicacion."Cod. Almacen", prm_Ubicacion."Cod. Bin");
        rContenido.SetRange("No. Producto", prm_Producto);
        exit(not rContenido.IsEmpty());
    end;

    /// <summary>
    /// ProponerUbicacionCon limitado a las ubicaciones de picking, con la estrategia estándar y
    /// sin exclusiones. Es la de las reubicaciones. Sin hueco devuelve '' y en prm_Motivo el
    /// porqué, contado sobre las de picking.
    /// </summary>
    procedure ProponerEnPicking(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_UM: Code[10]; prm_Cantidad: Decimal; var prm_Motivo: Text): Code[20]
    var
        codigo: Code[20];
    begin
        TipoForzado := TipoForzado::Picking;
        codigo := ProponerUbicacionCon("Estrategia Ubicacion SGA"::Estandar, '', prm_Almacen, prm_Producto, prm_Lote, prm_UM, prm_Cantidad, prm_Motivo);
        TipoForzado := TipoForzado::" ";
        exit(codigo);
    end;

    /// <summary>
    /// Si la ubicación prm_Ubicacion, que tiene que ser de picking, puede recibir
    /// prm_CantidadBase del producto con las mismas reglas que la propuesta (MotivoRechazo).
    /// </summary>
    procedure AdmiteEnPicking(prm_Almacen: Code[10]; prm_Ubicacion: Code[20]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_CantidadBase: Decimal): Boolean
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        if not rUbicacionSGA.Get(prm_Almacen, prm_Ubicacion) then
            exit(false);
        exit(UbicacionAdmite(rUbicacionSGA, prm_Producto, prm_Lote, rUbicacionSGA."Tipo Ubicacion"::Picking, cUM.EnPales(prm_Producto, prm_CantidadBase)));
    end;

    /// <summary>
    /// La estrategia dentro de las ubicaciones de un tipo. prm_Entrada es lo que ocupa la
    /// cantidad, en palés. Con hueco, prm_Motivo dice cómo se ha elegido.
    /// </summary>
    local procedure ProponerDeTipo(prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Estrategia: Enum "Estrategia Ubicacion SGA"; prm_Excluidas: Text; prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Entrada: Decimal; var prm_Motivo: Text) codigo: Code[20]
    var
        MotivoFijaTxt: Label 'Ubicación fija del producto.';
        MotivoConsolidacionTxt: Label 'Ya hay este producto ahí: se consolida.';
        MotivoPrimeraLibreTxt: Label 'Primer hueco con sitio en el orden de recorrido (pasillo, hueco y nivel, según la "Secuencia picking" de cada ubicación).';
        MotivoPrimeraVaciaTxt: Label 'Primer hueco vacío en el orden de recorrido (pasillo, hueco y nivel, según la "Secuencia picking" de cada ubicación).';
    begin
        prm_Motivo := '';
        case prm_Estrategia of
            prm_Estrategia::"Solo Ubicacion Fija":
                begin
                    codigo := BuscarFija(prm_Almacen, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada, prm_Excluidas);
                    if codigo <> '' then
                        prm_Motivo := MotivoFijaTxt;
                end;
            prm_Estrategia::"Solo Hueco Vacio":
                begin
                    codigo := BuscarLibre(prm_Almacen, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada, prm_Excluidas, true);
                    if codigo <> '' then
                        prm_Motivo := MotivoPrimeraVaciaTxt;
                end;
            prm_Estrategia::"Primera Libre por Ruta":
                begin
                    codigo := BuscarLibre(prm_Almacen, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada, prm_Excluidas, false);
                    if codigo <> '' then
                        prm_Motivo := MotivoPrimeraLibreTxt;
                end;
            else begin
                // Estándar: su casa, si no consolidar, si no el primer hueco por ruta.
                // Priorizar consolidación: lo mismo sin mirar su casa.
                if prm_Estrategia <> prm_Estrategia::"Priorizar Consolidacion" then begin
                    codigo := BuscarFija(prm_Almacen, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada, prm_Excluidas);
                    if codigo <> '' then begin
                        prm_Motivo := MotivoFijaTxt;
                        exit;
                    end;
                end;
                codigo := BuscarConsolidacion(prm_Almacen, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada, prm_Excluidas);
                if codigo <> '' then begin
                    prm_Motivo := MotivoConsolidacionTxt;
                    exit;
                end;
                codigo := BuscarLibre(prm_Almacen, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada, prm_Excluidas, false);
                if codigo <> '' then
                    prm_Motivo := MotivoPrimeraLibreTxt;
            end;
        end;
    end;

    /// <summary>
    /// Ubicación guiada ("Ubicar producto"): desglosa la cantidad en palés y un resto
    /// (Desglosar de "Unidades Producto SGA", con el palé de la ficha) y propone un hueco para
    /// cada trozo, en orden y sin dar el mismo hueco a dos. Las líneas quedan Pendiente con el
    /// hueco propuesto también como confirmado, o "Sin Sitio" con el motivo. Como mucho
    /// MaxLineasDesglose líneas, para que una unidad mal configurada no genere miles: lo que
    /// no entra no se propone y queda en "Pendiente de ubicar".
    /// </summary>
    procedure ProponerDesglose(prm_Estrategia: Enum "Estrategia Ubicacion SGA"; prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_CantidadBase: Decimal; var TempLinea: Record "Linea Ubicacion SGA" temporary)
    var
        cStock: Codeunit "Consulta Stock SGA";
        excluidas: Text;
        motivo: Text;
        hueco: Code[20];
        MaxLineasDesglose: Integer;
    begin
        cStock.TestLoteIndicado(prm_Producto, prm_Lote);
        MaxLineasDesglose := 200;
        // El tope corta el desglose al crearlo, por si una cantidad desorbitada o una unidad mal
        // configurada diera miles de palés.
        cUM.Desglosar(prm_Producto, prm_CantidadBase, '', MaxLineasDesglose, TempLinea);

        // Por la clave (Linea): las exclusiones se acumulan en el orden del desglose.
        if TempLinea.FindSet() then
            repeat
                hueco := ProponerUbicacionCon(prm_Estrategia, excluidas, prm_Almacen, prm_Producto, prm_Lote,
                                              TempLinea."Cod. Unidad Medida", TempLinea.Cantidad, motivo);
                TempLinea.Origen := TempLinea.Origen::Manual;
                TempLinea."Cod. Almacen" := prm_Almacen;
                TempLinea."No. Lote" := prm_Lote;
                TempLinea."Ubicacion Propuesta" := hueco;
                TempLinea."Ubicacion Confirmada" := hueco;
                // Sin hueco, el motivo ya trae la causa.
                if hueco = '' then
                    TempLinea.Estado := TempLinea.Estado::"Sin Sitio"
                else begin
                    TempLinea.Estado := TempLinea.Estado::Pendiente;
                    excluidas := AnadirExclusion(excluidas, hueco);
                end;
                TempLinea.Motivo := CopyStr(motivo, 1, MaxStrLen(TempLinea.Motivo));
                TempLinea.Modify();
            until TempLinea.Next() = 0;
        TempLinea.Reset();
    end;

    /// <summary>
    /// Explica por qué no se ha podido proponer ningún hueco y qué hacer:
    ///   - no hay ninguna ubicación de almacenamiento ni de picking (o de picking, con ProponerEnPicking);
    ///   - la mayoría están sin sitio y el producto no tiene palé: falta en su ficha, porque sin
    ///     él no se mide lo que ocupa;
    ///   - si no, "No hay sitio para…", una frase por tipo (almacenamiento y picking) con
    ///     cuántas hay y cuántas por cada motivo (llenas o sin sitio, bloqueadas, reservadas a
    ///     otra entrada o a otro producto, con otro producto o lote, esperando una reposición,
    ///     picking del producto completo, con sitio pero no vacías si la búsqueda solo usa huecos
    ///     vacíos, o descartadas en esta búsqueda), y al final "Para ubicarlo:" con lo que se
    ///     puede hacer según esos motivos.
    /// Clasifica cada ubicación con MotivoRechazo, la misma regla que la propuesta. Las de zonas
    /// que no son para el producto (CargarZonasProducto) no se cuentan, y el mensaje dice a qué
    /// zonas se limita: con las zonas reservadas al producto llenas, que no queda espacio en ellas.
    /// </summary>
    procedure ExplicarSinHuecoLote(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_UM: Code[10]; prm_Cantidad: Decimal; prm_SoloVacios: Boolean): Text
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        um: Code[10];
        deUso: array[2] of Integer;
        motivo: Integer;
        t: Integer;
        entrada: Decimal;
        cuenta: array[2, 10] of Integer;
        porTipo: Text;
        detalle: Text;
        hacer: Text;
        tiposLlenos: Text;
        donde: Text;
        deTipo: Text;
        AlmacenZonaTxt: Label '%1, zona %2', Comment = '%1 = almacén, %2 = zona';
        ZonasDelProductoTxt: Label '%1, zonas reservadas al producto: %2', Comment = '%1 = almacén (y zona), %2 = zonas';
        FueraDeReservadasTxt: Label '%1, fuera de las zonas reservadas a otros productos', Comment = '%1 = almacén (y zona)';
        AlmacenamientoOPickingTxt: Label 'almacenamiento ni de picking';
        SinUbicacionesTxt: Label 'No hay ninguna ubicación de %1 en el almacén %2. Ponga el "Tipo ubicación" a las ubicaciones donde se guarda la mercancía: Almacenamiento o Picking.', Comment = '%1 = tipo, %2 = almacén';
        SinPaleTxt: Label 'El producto %1 no tiene palé en su ficha y la capacidad de las ubicaciones se cuenta en palés: sin él, %2 %3 no se pueden medir. Ponga su palé en "Cód. palé por defecto".', Comment = '%1 = producto, %2 = cantidad, %3 = unidad';
        SinSitioCabeceraTxt: Label 'No hay sitio para %1 %2 (almacén %3).', Comment = '%1 = cantidad, %2 = unidad, %3 = almacén (y zona)';
        TipoTxt: Label ' %1 (%2 ubicaciones): %3.', Comment = '%1 = tipo de ubicación, %2 = número, %3 = detalle por motivo';
        ParaUbicarloTxt: Label ' Para ubicarlo: %1.', Comment = '%1 = qué hacer';
        TodasSinSitioTxt: Label 'todas llenas o sin sitio';
        SinSitioTxt: Label '%1 llenas o sin sitio', Comment = '%1 = número';
        BloqueadasTxt: Label '%1 bloqueadas', Comment = '%1 = número';
        ReservadasEntradaTxt: Label '%1 reservadas para otra entrada que se está ubicando', Comment = '%1 = número';
        ReservadasTxt: Label '%1 reservadas a otro producto ("Producto fijo")', Comment = '%1 = número';
        OtroProductoTxt: Label '%1 con otro producto (no aceptan mezcla)', Comment = '%1 = número';
        OtroLoteTxt: Label '%1 con otro lote (no aceptan mezcla de lotes)', Comment = '%1 = número';
        ReubicacionTxt: Label '%1 vacías, esperando una reposición de otro producto', Comment = '%1 = número';
        PickingCompletoTxt: Label '%1 libres, pero el producto ya ocupa su máximo de ubicaciones de picking (%2)', Comment = '%1 = número, %2 = máximo de picking por producto';
        NoVaciasTxt: Label '%1 con sitio, pero no vacías (los palés solo van a huecos vacíos)', Comment = '%1 = número';
        YaPropuestasTxt: Label '%1 con sitio, pero ya propuestas a otras líneas o son la de origen', Comment = '%1 = número';
        OTipoTxt: Label '%1 o de %2', Comment = '%1 = tipo, %2 = otro tipo';
        LiberarHacerTxt: Label 'libere o cree ubicaciones de %1', Comment = '%1 = tipo de ubicación';
        PickingHacerTxt: Label 'suba "Máx. ubicaciones de picking por producto" (ahora %1)', Comment = '%1 = máximo actual';
        NoVaciasHacerTxt: Label 'ubíquelo a mano con Ubicar producto en una de las que tienen sitio';
        BloqueadasHacerTxt: Label 'desbloquee las ubicaciones o zonas que ya no lo necesiten';
        ReservadasEntradaHacerTxt: Label 'libere las reservas de entradas que ya no se están ubicando (Liberar reserva en Ubicaciones SGA)';
        ReservadasHacerTxt: Label 'quite el "Producto fijo" de las que ya no lo necesiten';
        MezclaHacerTxt: Label 'marque "Permite mezcla de productos" o "Permite mezcla de lotes" donde se pueda mezclar';
    begin
        um := prm_UM;
        if um = '' then
            um := cUM.UMBase(prm_Producto);

        // Con la búsqueda limitada a una zona (ProponerEnZona) se cuentan solo las suyas, y los
        // mensajes dicen "almacén X, zona Y"; limitada a picking (ProponerEnPicking), solo ese tipo.
        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        donde := prm_Almacen;
        if ZonaDestino <> '' then begin
            rUbicacionSGA.SetRange("Cod. Zona SGA", ZonaDestino);
            donde := StrSubstNo(AlmacenZonaTxt, prm_Almacen, ZonaDestino);
        end;
        // Solo cuentan las zonas del producto (CargarZonasProducto): si son suyas y se llenan, el
        // mensaje dice que no queda sitio en ellas.
        CargarZonasProducto(prm_Almacen, prm_Producto);
        if ZonasProducto.Count() > 0 then
            donde := StrSubstNo(ZonasDelProductoTxt, donde, TextoZonasProducto())
        else
            if not TempZonaReservada.IsEmpty() then
                donde := StrSubstNo(FueraDeReservadasTxt, donde);
        if TipoForzado <> TipoForzado::" " then begin
            rUbicacionSGA.SetRange("Tipo Ubicacion", TipoForzado);
            deTipo := LowerCase(Format(TipoForzado));
        end else begin
            rUbicacionSGA.SetFilter("Tipo Ubicacion", '<>%1', rUbicacionSGA."Tipo Ubicacion"::" ");
            deTipo := AlmacenamientoOPickingTxt;
        end;
        // Las ubicaciones se cuentan al recorrerlas, y si están vacías, en la misma lectura.
        if prm_SoloVacios then
            rUbicacionSGA.SetAutoCalcFields("Lineas Contenido");
        if not rUbicacionSGA.FindSet() then
            exit(StrSubstNo(SinUbicacionesTxt, deTipo, donde));

        // Se cuenta por tipo (el ordinal: 1 picking, 2 almacenamiento) y por motivo. cuenta:
        // 1 bloqueadas, 2 reservadas a otro producto, 3 descartadas en la búsqueda, 4 sin sitio,
        // 5 otro producto, 6 otro lote, 7 esperando una reubicación, 8 picking del producto
        // completo, 9 reservadas para otra entrada, 10 no vacías (búsqueda de vacíos).
        entrada := cUM.EnPales(prm_Producto, cUM.EnBase(prm_Producto, um, prm_Cantidad));
        repeat
            motivo := MotivoRechazo(rUbicacionSGA, prm_Producto, prm_Lote, rUbicacionSGA."Tipo Ubicacion", entrada);
            t := rUbicacionSGA."Tipo Ubicacion".AsInteger();
            // Las de zonas que no son para el producto (11) no cuentan: no son sitio para él.
            if (motivo <> 11) and (t in [1, 2]) then begin
                deUso[t] += 1;
                case true of
                    (motivo = 0) and prm_SoloVacios and (rUbicacionSGA."Lineas Contenido" > 0):
                        cuenta[t, 10] += 1;
                    motivo = 0:
                        cuenta[t, 3] += 1;
                    motivo in [1, 2, 4, 5, 6, 7, 8, 9]:
                        cuenta[t, motivo] += 1;
                end;
            end;
        until rUbicacionSGA.Next() = 0;
        if deUso[1] + deUso[2] = 0 then
            exit(StrSubstNo(SinUbicacionesTxt, deTipo, donde));

        // Sin palé en la ficha, lo que ocupa se cuenta en unidades base y casi nunca cabe: si la
        // mayoría están sin sitio, lo que falta es el palé.
        if ((cuenta[1, 4] + cuenta[2, 4]) * 2 >= deUso[1] + deUso[2]) and (cUM.UMPale(prm_Producto) = '') then
            exit(StrSubstNo(SinPaleTxt, prm_Producto, prm_Cantidad, um));

        // Una frase por tipo, almacenamiento primero, con cuántas hay por cada motivo.
        for t := 2 downto 1 do
            if deUso[t] > 0 then begin
                detalle := '';
                if cuenta[t, 4] = deUso[t] then
                    detalle := TodasSinSitioTxt
                else begin
                    AnadirCuenta(detalle, cuenta[t, 4], SinSitioTxt);
                    AnadirCuenta(detalle, cuenta[t, 1], BloqueadasTxt);
                    AnadirCuenta(detalle, cuenta[t, 9], ReservadasEntradaTxt);
                    AnadirCuenta(detalle, cuenta[t, 2], ReservadasTxt);
                    AnadirCuenta(detalle, cuenta[t, 5], OtroProductoTxt);
                    AnadirCuenta(detalle, cuenta[t, 6], OtroLoteTxt);
                    AnadirCuenta(detalle, cuenta[t, 7], ReubicacionTxt);
                    if cuenta[t, 8] > 0 then
                        AnadirTexto(detalle, StrSubstNo(PickingCompletoTxt, cuenta[t, 8], MaxPickingProducto), ', ');
                    AnadirCuenta(detalle, cuenta[t, 10], NoVaciasTxt);
                    AnadirCuenta(detalle, cuenta[t, 3], YaPropuestasTxt);
                end;
                porTipo += StrSubstNo(TipoTxt, "Tipo Ubicacion SGA".FromInteger(t), deUso[t], detalle);
            end;

        // Qué hacer, según lo que lo impide.
        if cuenta[2, 4] > 0 then
            tiposLlenos := LowerCase(Format("Tipo Ubicacion SGA"::Almacenamiento));
        if cuenta[1, 4] > 0 then
            if tiposLlenos = '' then
                tiposLlenos := LowerCase(Format("Tipo Ubicacion SGA"::Picking))
            else
                tiposLlenos := StrSubstNo(OTipoTxt, tiposLlenos, LowerCase(Format("Tipo Ubicacion SGA"::Picking)));
        if tiposLlenos <> '' then
            AnadirTexto(hacer, StrSubstNo(LiberarHacerTxt, tiposLlenos), '; ');
        if cuenta[1, 8] > 0 then
            AnadirTexto(hacer, StrSubstNo(PickingHacerTxt, MaxPickingProducto), '; ');
        if cuenta[1, 10] + cuenta[2, 10] > 0 then
            AnadirTexto(hacer, NoVaciasHacerTxt, '; ');
        if cuenta[1, 1] + cuenta[2, 1] > 0 then
            AnadirTexto(hacer, BloqueadasHacerTxt, '; ');
        if cuenta[1, 9] + cuenta[2, 9] > 0 then
            AnadirTexto(hacer, ReservadasEntradaHacerTxt, '; ');
        if cuenta[1, 2] + cuenta[2, 2] > 0 then
            AnadirTexto(hacer, ReservadasHacerTxt, '; ');
        if cuenta[1, 5] + cuenta[2, 5] + cuenta[1, 6] + cuenta[2, 6] > 0 then
            AnadirTexto(hacer, MezclaHacerTxt, '; ');
        if hacer <> '' then
            hacer := StrSubstNo(ParaUbicarloTxt, hacer);

        exit(StrSubstNo(SinSitioCabeceraTxt, prm_Cantidad, um, donde) + porTipo + hacer);
    end;

    /// <summary>
    /// Para ExplicarSinHuecoLote: añade "prm_Cuantas + etiqueta" a la lista, si hay alguna.
    /// </summary>
    local procedure AnadirCuenta(var prm_Texto: Text; prm_Cuantas: Integer; prm_Etiqueta: Text)
    begin
        if prm_Cuantas > 0 then
            AnadirTexto(prm_Texto, StrSubstNo(prm_Etiqueta, prm_Cuantas), ', ');
    end;

    /// <summary>
    /// Añade prm_Parte a prm_Texto, con prm_Separador delante si ya tenía algo.
    /// </summary>
    local procedure AnadirTexto(var prm_Texto: Text; prm_Parte: Text; prm_Separador: Text)
    begin
        if prm_Texto <> '' then
            prm_Texto += prm_Separador;
        prm_Texto += prm_Parte;
    end;

    /// <summary>
    /// Casa del producto en ese tipo de ubicación: las reservadas a él ("Producto fijo"), por
    /// ruta. Solo si siguen admitiéndolo.
    /// </summary>
    local procedure BuscarFija(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Entrada: Decimal; prm_Excluidas: Text): Code[20]
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        FiltrarCandidatas(rUbicacionSGA, prm_Almacen, prm_Tipo, prm_Excluidas);
        rUbicacionSGA.SetRange("Producto Fijo", prm_Producto);
        exit(PrimeraQueAdmite(rUbicacionSGA, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada));
    end;

    /// <summary>
    /// La primera ubicación filtrada en prm_Ubicacion, por su orden, que admite la entrada. En
    /// blanco si ninguna.
    /// </summary>
    local procedure PrimeraQueAdmite(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Entrada: Decimal): Code[20]
    begin
        if prm_Ubicacion.FindSet() then
            repeat
                if UbicacionAdmite(prm_Ubicacion, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada) then
                    exit(prm_Ubicacion."Cod. Bin");
            until prm_Ubicacion.Next() = 0;
        exit('');
    end;

    /// <summary>
    /// Hueco vacío para un palé completo del producto, en la ubicación por huecos libres de Cod.
    /// "Carga Inicial SGA": un tipo y luego el otro, en el orden de TipoPorOrden; en cada tipo, los
    /// reservados a ese producto y luego el siguiente libre de la ruta. Mismas reglas que la
    /// propuesta, pero solo huecos vacíos.
    ///
    /// Los huecos sin producto fijo se recorren con un cursor por tipo y por grupo de zonas del
    /// producto (SiguienteHuecoRuta) que solo avanza y que vive en esta instancia del codeunit.
    /// Vale porque, vacío, sin producto fijo y de las zonas del producto, un hueco admite un palé
    /// de cualquiera del mismo grupo: el que se salta una vez no le sirve a nadie de ese grupo
    /// después. Así no se recorre la nave entera por cada palé. Para volver a empezar, Clear de la
    /// instancia. Con el picking del producto completo (FijarPickingPrimero) no se mueve el
    /// cursor de picking: ese hueco sigue sirviendo al siguiente producto.
    ///
    /// Con FijarFondosAlFinal, los fondos de pasillo solo se miran agotado todo lo demás, y en
    /// ellos no se busca uno vacío sino el primero con sitio para un palé de prm_Lote: un fondo
    /// lleva varios palés y es el último recurso, así que se llena.
    /// </summary>
    procedure ProponerHuecoPaleRuta(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; var prm_Motivo: Text): Code[20]
    var
        rFijo: Record "Ubicacion SGA";
        orden: Integer;
        pasada: Integer;
        tipo: Enum "Tipo Ubicacion SGA";
        codigo: Code[20];
        HuecoReservadoLbl: Label '%1: hueco reservado al producto.', Comment = '%1 = tipo de ubicación';
        HuecoRutaLbl: Label '%1: hueco vacío siguiendo la ruta.', Comment = '%1 = tipo de ubicación';
    begin
        PickingCompleto := PickingDelProductoCompleto(prm_Almacen, prm_Producto);
        for pasada := 1 to PasadasFondo() do begin
            SoloFondos := pasada = 2;
            for orden := 1 to 2 do begin
                tipo := TipoPorOrden(orden);
                if SoloFondos then begin
                    codigo := BuscarLibre(prm_Almacen, prm_Producto, prm_Lote, tipo, 1, '', false);
                    // Los fondos solo se usan en la carga inicial, que no enseña lo ubicado: sin motivo.
                    if codigo <> '' then begin
                        SoloFondos := false;
                        exit(codigo);
                    end;
                end else begin
                    // Un palé completo ocupa uno.
                    FiltrarCandidatas(rFijo, prm_Almacen, tipo, '');
                    rFijo.SetRange("Producto Fijo", prm_Producto);
                    if rFijo.FindSet() then
                        repeat
                            if VaciaYAdmite(rFijo, prm_Producto, tipo) then begin
                                prm_Motivo := MotivoConZona(prm_Almacen, prm_Producto, rFijo."Cod. Bin", StrSubstNo(HuecoReservadoLbl, tipo));
                                exit(rFijo."Cod. Bin");
                            end;
                        until rFijo.Next() = 0;

                    if not (PickingCompleto and (tipo = tipo::Picking)) then
                        if SiguienteHuecoRuta(orden, prm_Almacen, prm_Producto) then begin
                            prm_Motivo := MotivoConZona(prm_Almacen, prm_Producto, HuecoRuta."Cod. Bin", StrSubstNo(HuecoRutaLbl, tipo));
                            exit(HuecoRuta."Cod. Bin");
                        end;
                end;
            end;
        end;
        SoloFondos := false;
        exit('');
    end;

    /// <summary>
    /// Un sitio para un lote entero sin partirlo en palés (la materia prima en la carga inicial,
    /// donde no se busca precisión): primero donde ya está el producto, después el primer hueco
    /// vacío de la ruta y si no el primero con sitio; en almacenamiento y luego en picking. Cuenta
    /// el lote como un palé, porque una materia prima sin palé en su ficha contaría cada unidad
    /// como un palé y no cabría en ningún sitio. En blanco si no hay ninguno.
    /// </summary>
    procedure ProponerSitioLote(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]): Code[20]
    var
        tipo: Enum "Tipo Ubicacion SGA";
        orden: Integer;
        pasada: Integer;
        codigo: Code[20];
    begin
        // Con FijarFondosAlFinal, primero sin los fondos de pasillo y luego solo en ellos.
        for pasada := 1 to PasadasFondo() do begin
            SoloFondos := pasada = 2;
            for orden := 1 to 2 do begin
                if orden = 1 then
                    tipo := tipo::Almacenamiento
                else
                    tipo := tipo::Picking;
                codigo := BuscarConsolidacion(prm_Almacen, prm_Producto, prm_Lote, tipo, 1, '');
                if codigo = '' then
                    codigo := BuscarLibre(prm_Almacen, prm_Producto, prm_Lote, tipo, 1, '', true);
                if codigo = '' then
                    codigo := BuscarLibre(prm_Almacen, prm_Producto, prm_Lote, tipo, 1, '', false);
                if codigo <> '' then begin
                    SoloFondos := false;
                    exit(codigo);
                end;
            end;
        end;
        SoloFondos := false;
        exit('');
    end;

    /// <summary>
    /// Deja en HuecoRuta el siguiente hueco vacío sin producto fijo que admite un palé del
    /// producto, en el tipo prm_Orden (el de TipoPorOrden). Hay un cursor por tipo y por grupo de
    /// zonas del producto (CargarZonasProducto): un hueco de una zona reservada que un producto
    /// se salta puede servir a otro de otro grupo. Cada cursor recuerda el último hueco que dio y
    /// sigue desde él. False si ya no queda.
    /// </summary>
    local procedure SiguienteHuecoRuta(prm_Orden: Integer; prm_Almacen: Code[10]; prm_Producto: Code[20]): Boolean
    var
        clave: Text;
        ultimo: Code[20];
        hay: Boolean;
    begin
        CargarZonasProducto(prm_Almacen, prm_Producto);
        // Los fondos van aparte (SoloFondos): un cursor que los salta no vale para buscarlos.
        clave := Format(prm_Orden) + '|' + Format(SoloFondos) + '|' + TextoZonasProducto();
        if HuecosRutaAgotados.Contains(clave) then
            exit(false);

        HuecoRuta.Reset();
        FiltrarCandidatas(HuecoRuta, prm_Almacen, TipoPorOrden(prm_Orden), '');
        HuecoRuta.SetRange("Producto Fijo", '');
        // Get trae los campos de la clave de recorrido del último hueco; Find sigue desde él.
        if UltimoHuecoRuta.Get(clave, ultimo) and HuecoRuta.Get(prm_Almacen, ultimo) then
            hay := HuecoRuta.Find('=>')
        else
            hay := HuecoRuta.FindSet();

        if hay then
            repeat
                if VaciaYAdmite(HuecoRuta, prm_Producto, TipoPorOrden(prm_Orden)) then begin
                    UltimoHuecoRuta.Set(clave, HuecoRuta."Cod. Bin");
                    exit(true);
                end;
            until HuecoRuta.Next() = 0;

        HuecosRutaAgotados.Add(clave);
        exit(false);
    end;

    /// <summary>
    /// El orden en que se buscan los tipos al ubicar: 1 almacenamiento y 2 picking, o al revés
    /// con FijarPickingPrimero.
    /// </summary>
    local procedure TipoPorOrden(prm_Orden: Integer): Enum "Tipo Ubicacion SGA"
    begin
        if (prm_Orden = 1) xor PickingPrimero then
            exit("Tipo Ubicacion SGA"::Almacenamiento);
        exit("Tipo Ubicacion SGA"::Picking);
    end;

    /// <summary>
    /// Ubicación sin contenido que admite un palé del producto. Lo vacío se cuenta en el
    /// contenido y no en el estado guardado: el cursor de ProponerHuecoPaleRuta lee los huecos
    /// por adelantado, y la carga puede haber llenado alguno después.
    /// </summary>
    local procedure VaciaYAdmite(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]; prm_Tipo: Enum "Tipo Ubicacion SGA"): Boolean
    begin
        if not prm_Ubicacion.EstaVacia() then
            exit(false);

        exit(UbicacionAdmite(prm_Ubicacion, prm_Producto, '', prm_Tipo, 1));
    end;

    /// <summary>
    /// Comprueba si una ubicación cae fuera por el filtro de exclusiones. Se resuelve con un
    /// Record filtrado porque prm_Excluidas es un filtro de AL, no una lista que se pueda comparar.
    ///
    /// Los dos filtros sobre "Cod. Bin" van en grupos distintos a propósito: dentro del mismo
    /// grupo el segundo SetFilter sustituiría al primero en lugar de sumarse.
    /// </summary>
    local procedure EstaExcluida(prm_Almacen: Code[10]; prm_Codigo: Code[20]; prm_Excluidas: Text): Boolean
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        if prm_Excluidas = '' then
            exit(false);

        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        rUbicacionSGA.SetRange("Cod. Bin", prm_Codigo);
        rUbicacionSGA.FilterGroup(10);
        rUbicacionSGA.SetFilter("Cod. Bin", prm_Excluidas);
        rUbicacionSGA.FilterGroup(0);

        exit(rUbicacionSGA.IsEmpty());
    end;

    /// <summary>
    /// Suma un hueco al filtro de exclusiones que recibe ProponerUbicacionCon, en el formato que
    /// entiende SetFilter ('&lt;&gt;A&amp;&lt;&gt;B'). Un código en blanco no añade nada. Es la pareja de
    /// EstaExcluida: quien ubica varias cosas a la vez lo usa para no dar el mismo hueco a dos.
    /// </summary>
    procedure AnadirExclusion(prm_Filtro: Text; prm_Codigo: Code[20]): Text
    begin
        if prm_Codigo = '' then
            exit(prm_Filtro);

        if prm_Filtro = '' then
            exit('<>' + prm_Codigo);

        exit(prm_Filtro + '&<>' + prm_Codigo);
    end;

    /// <summary>
    /// Error si la ubicación no es una ubicación SGA del almacén (con su ficha): es la única
    /// comprobación de que una ubicación existe, para cualquier movimiento, también la que lee
    /// el preparador en el picking. No comprueba nada si el almacén o la ubicación van en
    /// blanco: eso lo decide quien llama.
    /// </summary>
    procedure ComprobarUbicacionExiste(prm_Almacen: Code[10]; prm_Ubicacion: Code[20])
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        UbicacionNoExisteErr: Label 'La ubicación %1 no existe en SGA para el almacén %2.', Comment = '%1 = ubicación, %2 = almacén';
    begin
        if (prm_Almacen = '') or (prm_Ubicacion = '') then
            exit;

        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        rUbicacionSGA.SetRange("Cod. Bin", prm_Ubicacion);
        if rUbicacionSGA.IsEmpty() then
            Error(UbicacionNoExisteErr, prm_Ubicacion, prm_Almacen);
    end;

    /// <summary>
    /// Ubicación de ese tipo que ya tiene ese producto y aún admite más: agrupar antes que
    /// dispersar. Se queda con la más cercana en la ruta.
    /// </summary>
    local procedure BuscarConsolidacion(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Entrada: Decimal; prm_Excluidas: Text): Code[20]
    var
        rContenido: Record "Contenido Ubicacion SGA";
        rUbicacionSGA: Record "Ubicacion SGA";
        vistas: List of [Code[20]];
        mejorSecuencia: Integer;
        mejorCodigo: Code[20];
    begin
        rContenido.SetRange("Cod. Almacen", prm_Almacen);
        rContenido.SetRange("No. Producto", prm_Producto);
        rContenido.SetLoadFields("Cod. Bin");
        if not rContenido.FindSet() then
            exit('');

        // Cada ubicación del producto se lee con los filtros de las candidatas (tipo, zona,
        // exclusiones…): una lectura que ya descarta lo que no sirve. La ubicación va en otro
        // grupo de filtros para no pisar el de las exclusiones, que es del mismo campo.
        FiltrarCandidatas(rUbicacionSGA, prm_Almacen, prm_Tipo, prm_Excluidas);
        rUbicacionSGA.FilterGroup(10);
        mejorCodigo := '';
        mejorSecuencia := 0;
        repeat
            // Hay una línea por lote y palé: cada ubicación se evalúa una sola vez.
            if not vistas.Contains(rContenido."Cod. Bin") then begin
                vistas.Add(rContenido."Cod. Bin");
                rUbicacionSGA.SetRange("Cod. Bin", rContenido."Cod. Bin");
                if rUbicacionSGA.FindFirst() then
                    if UbicacionAdmite(rUbicacionSGA, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada) then
                        if (mejorCodigo = '') or (rUbicacionSGA."Secuencia Picking" < mejorSecuencia) then begin
                            mejorSecuencia := rUbicacionSGA."Secuencia Picking";
                            mejorCodigo := rUbicacionSGA."Cod. Bin";
                        end;
            end;
        until rContenido.Next() = 0;

        exit(mejorCodigo);
    end;

    /// <summary>
    /// Primer hueco de ese tipo que admita el producto, siguiendo la ruta física. Con
    /// prm_SoloVacias, solo los completamente vacíos (estrategia "Solo hueco vacío", la de los
    /// ensamblados: lo que sale de producción va a un hueco limpio).
    /// </summary>
    local procedure BuscarLibre(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Entrada: Decimal; prm_Excluidas: Text; prm_SoloVacias: Boolean): Code[20]
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        FiltrarCandidatas(rUbicacionSGA, prm_Almacen, prm_Tipo, prm_Excluidas);
        // El estado guardado lo deja al día cada movimiento: así no se lee el contenido de nadie.
        if prm_SoloVacias then
            rUbicacionSGA.SetRange("Estado SGA", rUbicacionSGA."Estado SGA"::Vacia);
        exit(PrimeraQueAdmite(rUbicacionSGA, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada));
    end;

    /// <summary>
    /// Huecos que se recorren por la ruta buscando sitio: del tipo que toca, sin bloquear, de la
    /// zona de ProponerEnZona (si la hay) y fuera de las exclusiones. Las demás las descartaría
    /// igual MotivoRechazo; filtrarlas aquí evita leerlas una a una.
    /// </summary>
    local procedure FiltrarCandidatas(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Almacen: Code[10]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Excluidas: Text)
    begin
        prm_Ubicacion.SetCurrentKey("Cod. Almacen", "Tipo Ubicacion", "Secuencia Picking", "Cod. Bin");
        prm_Ubicacion.FiltrarUtiles(prm_Almacen);
        prm_Ubicacion.SetRange("Tipo Ubicacion", prm_Tipo);
        if ZonaDestino <> '' then
            prm_Ubicacion.SetRange("Cod. Zona SGA", ZonaDestino);
        // Fondos al final (FijarFondosAlFinal): en cada pasada, o sin fondos o solo fondos.
        if FondosAlFinal then
            prm_Ubicacion.SetRange(Fondo, SoloFondos);
        if prm_Excluidas <> '' then
            prm_Ubicacion.SetFilter("Cod. Bin", prm_Excluidas);
    end;

    /// <summary>
    /// Comprobación de si una ubicación puede recibir el producto. Es la criba para
    /// proponer; la validación que manda es la de Cod. "Gestion Contenido SGA" al registrar.
    /// </summary>
    local procedure UbicacionAdmite(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Entrada: Decimal): Boolean
    begin
        exit(MotivoRechazo(prm_Ubicacion, prm_Producto, prm_Lote, prm_Tipo, prm_Entrada) = 0);
    end;

    /// <summary>
    /// Por qué una ubicación no puede recibir el producto al proponer, en el orden en que se
    /// comprueba: 0 = sí puede; 3 = no es del tipo que se busca (o no tiene tipo, o es de otra
    /// zona que la de ProponerEnZona); 11 = es de una zona que no es para el producto
    /// (CargarZonasProducto); después la regla de la ubicación, la misma que al
    /// registrar (Ubicacion SGA.MotivoRechazoEntrada: 1 bloqueada, 9 reservada para otra entrada,
    /// 2 reservada a otro producto, 5 y 6 mezcla, 4 sin sitio); y, solo de la propuesta,
    ///   8 = de picking, y el producto ya ocupa las que permite FijarPickingPrimero;
    ///   7 = vacía de picking, pero es el destino de una reubicación pendiente de otro producto.
    /// La usan la propuesta (UbicacionAdmite) y la explicación de por qué no hay hueco
    /// (ExplicarSinHuecoLote), para que digan siempre lo mismo.
    ///
    /// prm_Entrada es lo que ocupa la cantidad, en palés: quien llama la calcula una vez para
    /// todas las ubicaciones que mira.
    /// </summary>
    local procedure MotivoRechazo(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_Tipo: Enum "Tipo Ubicacion SGA"; prm_Entrada: Decimal): Integer
    var
        rContenido: Record "Contenido Ubicacion SGA";
        rLineaPicking: Record "Linea Orden Picking SGA";
        motivo: Integer;
    begin
        // Solo el tipo que se busca, y nunca una ubicación sin tipo (muelles, ajustes…).
        if (prm_Tipo = prm_Tipo::" ") or (prm_Ubicacion."Tipo Ubicacion" <> prm_Tipo) then
            exit(3);
        // Fuera de la zona a la que se limita la búsqueda (ProponerEnZona), tampoco toca.
        if (ZonaDestino <> '') and (prm_Ubicacion."Cod. Zona SGA" <> ZonaDestino) then
            exit(3);
        // Zonas reservadas: el producto solo va a las suyas, y a una reservada solo el suyo.
        CargarZonasProducto(prm_Ubicacion."Cod. Almacen", prm_Producto);
        if not ZonaAdmiteProducto(prm_Ubicacion."Cod. Zona SGA") then
            exit(11);

        motivo := prm_Ubicacion.MotivoRechazoEntrada(prm_Producto, prm_Lote, prm_Entrada, ParaReserva, false, ZonasBloqueadas, cUM, rContenido);
        if motivo <> 0 then
            exit(motivo);

        // El producto ya ocupa las ubicaciones de picking que se le permiten: solo donde ya está
        // o en las reservadas a él.
        if PickingCompleto and (prm_Ubicacion."Tipo Ubicacion" = prm_Ubicacion."Tipo Ubicacion"::Picking) then
            if (prm_Ubicacion."Producto Fijo" <> prm_Producto) and not ProductoEnUbicacion(prm_Ubicacion, prm_Producto) then
                exit(8);

        // Una vacía de picking puede estar esperando la reposición de otro producto: ese hueco
        // ya tiene dueño y no se le propone a nadie más.
        if (prm_Ubicacion."Estado SGA" = prm_Ubicacion."Estado SGA"::Vacia) and
           (prm_Ubicacion."Tipo Ubicacion" = prm_Ubicacion."Tipo Ubicacion"::Picking)
        then
            if rLineaPicking.HayReposicionPendiente(prm_Ubicacion."Cod. Almacen", prm_Ubicacion."Cod. Bin", prm_Producto, true) then
                exit(7);
        exit(0);
    end;

    /// <summary>
    /// Por qué no se debería dejar el producto en la ubicación por la reserva de zonas
    /// (CargarZonasProducto), para avisar al registrar: dejarlo a mano fuera de su zona se avisa
    /// pero no se impide. En blanco si la zona es para el producto o si la ubicación no tiene tipo
    /// (muelles, ajustes): la reserva dice dónde se guarda, no por dónde pasa.
    /// </summary>
    procedure AvisoZonaProducto(var prm_Ubicacion: Record "Ubicacion SGA"; prm_Producto: Code[20]): Text
    var
        FueraDeSusZonasTxt: Label 'El producto %1 tiene reservadas las zonas %2, y la ubicación %3 no es de ellas.', Comment = '%1 = producto, %2 = zonas, %3 = ubicación';
        ZonaDeOtrosTxt: Label 'La ubicación %1 es de la zona %2, reservada a otros productos.', Comment = '%1 = ubicación, %2 = zona';
    begin
        if prm_Ubicacion."Tipo Ubicacion" = prm_Ubicacion."Tipo Ubicacion"::" " then
            exit('');
        CargarZonasProducto(prm_Ubicacion."Cod. Almacen", prm_Producto);
        if ZonaAdmiteProducto(prm_Ubicacion."Cod. Zona SGA") then
            exit('');
        if ZonasProducto.Count() > 0 then
            exit(StrSubstNo(FueraDeSusZonasTxt, prm_Producto, TextoZonasProducto(), prm_Ubicacion."Cod. Bin"));
        exit(StrSubstNo(ZonaDeOtrosTxt, prm_Ubicacion."Cod. Bin", prm_Ubicacion."Cod. Zona SGA"));
    end;

    /// <summary>
    /// La reserva de zonas para un producto: lee las zonas reservadas del almacén (Zona
    /// SGA.ReservadaAProductos) y deja en ZonasProducto las que admiten el producto
    /// (AdmiteProducto). La regla (ZonaAdmiteProducto): un producto que cumple alguna solo va a
    /// esas; uno que no cumple ninguna, nunca va a una zona reservada. Al proponer, lo que no la
    /// cumple no se propone (MotivoRechazo); al registrar solo se avisa (AvisoZonaProducto).
    /// No vuelve a leer nada si el almacén y el producto son los de la última vez; las zonas del
    /// almacén se leen una vez por instancia y almacén, como los bloqueos de zona.
    /// </summary>
    local procedure CargarZonasProducto(prm_Almacen: Code[10]; prm_Producto: Code[20])
    var
        rZona: Record "Zona SGA";
        rItem: Record Item;
    begin
        if (prm_Almacen = AlmacenZonas) and (prm_Producto = ProductoZonas) then
            exit;

        if prm_Almacen <> AlmacenZonas then begin
            TempZonaReservada.DeleteAll();
            rZona.SetRange("Cod. Almacen", prm_Almacen);
            rZona.SetLoadFields("Clase Articulo Reservada", "Descripcion Reservada");
            if rZona.FindSet() then
                repeat
                    if rZona.ReservadaAProductos() then begin
                        TempZonaReservada := rZona;
                        TempZonaReservada.Insert();
                    end;
                until rZona.Next() = 0;
            AlmacenZonas := prm_Almacen;
        end;

        ProductoZonas := prm_Producto;
        Clear(ZonasProducto);
        if TempZonaReservada.IsEmpty() then
            exit;
        rItem.SetLoadFields(Description, "Clase de articulo");
        if not rItem.Get(prm_Producto) then
            exit;
        if TempZonaReservada.FindSet() then
            repeat
                if TempZonaReservada.AdmiteProducto(rItem) then
                    ZonasProducto.Add(TempZonaReservada.Code);
            until TempZonaReservada.Next() = 0;
    end;

    /// <summary>
    /// El porqué de un hueco propuesto, con la zona delante si el producto tiene zonas reservadas
    /// (CargarZonasProducto): así quien ubica ve que el producto va a su sitio. Sin hueco o sin
    /// zonas reservadas, el porqué tal cual.
    /// </summary>
    local procedure MotivoConZona(prm_Almacen: Code[10]; prm_Producto: Code[20]; prm_Codigo: Code[20]; prm_Motivo: Text): Text
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        ZonaDelProductoTxt: Label 'Zona %1, reservada a este producto. %2', Comment = '%1 = zona, %2 = por qué ese hueco';
    begin
        if prm_Codigo = '' then
            exit(prm_Motivo);
        CargarZonasProducto(prm_Almacen, prm_Producto);
        if ZonasProducto.Count() = 0 then
            exit(prm_Motivo);
        exit(StrSubstNo(ZonaDelProductoTxt, rUbicacionSGA.ZonaDe(prm_Almacen, prm_Codigo), prm_Motivo));
    end;

    /// <summary>
    /// Si la zona prm_Zona es sitio para el producto cargado en CargarZonasProducto: con zonas
    /// propias, solo ellas; sin ellas, cualquiera menos las reservadas. Sin zona cuenta como no
    /// reservada.
    /// </summary>
    local procedure ZonaAdmiteProducto(prm_Zona: Code[10]): Boolean
    begin
        if ZonasProducto.Count() > 0 then
            exit(ZonasProducto.Contains(prm_Zona));
        if prm_Zona = '' then
            exit(true);
        exit(not TempZonaReservada.Get(AlmacenZonas, prm_Zona));
    end;

    /// <summary>
    /// Las zonas del producto cargado en CargarZonasProducto, separadas por comas, para los
    /// mensajes. En blanco si no tiene.
    /// </summary>
    local procedure TextoZonasProducto() texto: Text
    var
        zona: Code[10];
    begin
        foreach zona in ZonasProducto do
            if texto = '' then
                texto := zona
            else
                texto += ', ' + zona;
    end;

    /// <summary>
    /// Casa declarada de un producto en un almacén, sin mirar si cabe: la primera ubicación con
    /// él como "Producto Fijo". En blanco si no tiene.
    /// </summary>
    procedure UbicacionFijaProducto(prm_Almacen: Code[10]; prm_Producto: Code[20]): Code[20]
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        rUbicacionSGA.SetRange("Cod. Almacen", prm_Almacen);
        rUbicacionSGA.SetRange("Producto Fijo", prm_Producto);
        rUbicacionSGA.SetLoadFields("Cod. Bin");
        if rUbicacionSGA.FindFirst() then
            exit(rUbicacionSGA."Cod. Bin");
        exit('');
    end;

    /// <summary>
    /// Hueco para trasladar a otra zona: la propuesta de siempre (estrategia de la
    /// configuración, mismas reglas de tipo, capacidad y mezcla), pero solo entre las
    /// ubicaciones de prm_Zona y sin la de origen. Sin hueco devuelve '' y en prm_Motivo el
    /// porqué, contado sobre esa zona. Con la zona en blanco busca en todo el almacén.
    /// </summary>
    procedure ProponerEnZona(prm_Almacen: Code[10]; prm_Zona: Code[10]; prm_Origen: Code[20]; prm_Producto: Code[20]; prm_Lote: Code[50]; prm_UM: Code[10]; prm_Cantidad: Decimal; var prm_Motivo: Text): Code[20]
    var
        rConfig: Record "Config. SGA";
        codigo: Code[20];
    begin
        rConfig.ObtenerConfig();
        ZonaDestino := prm_Zona;
        codigo := ProponerUbicacionCon(rConfig."Estrategia Ubicacion", AnadirExclusion('', prm_Origen), prm_Almacen,
                                       prm_Producto, prm_Lote, prm_UM, prm_Cantidad, prm_Motivo);
        ZonaDestino := '';
        exit(codigo);
    end;

    /// <summary>
    /// Error si la ubicación no es de la zona. Una zona en blanco no exige nada.
    /// </summary>
    procedure TestUbicacionEnZona(prm_Almacen: Code[10]; prm_Ubicacion: Code[20]; prm_Zona: Code[10])
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        FueraDeZonaErr: Label 'La ubicación %1 no es de la zona %2.', Comment = '%1 = ubicación, %2 = zona';
    begin
        if (prm_Zona = '') or (prm_Ubicacion = '') then
            exit;
        if rUbicacionSGA.ZonaDe(prm_Almacen, prm_Ubicacion) <> prm_Zona then
            Error(FueraDeZonaErr, prm_Ubicacion, prm_Zona);
    end;

    /// <summary>
    /// Para quién se propone a partir de ahora en esta instancia: sus propias reservas no le
    /// cuentan como ocupadas. En blanco, cualquier reserva es de otro.
    /// </summary>
    procedure FijarReserva(prm_Para: Text)
    begin
        ParaReserva := prm_Para;
    end;

    /// <summary>
    /// Reserva un hueco para una entrada que se está ubicando (prm_Para) y suelta los que tenía
    /// esa misma entrada en esta sesión: cada entrada tiene un solo hueco reservado. False, sin
    /// cambiar nada, si el hueco ya está reservado para otra. Bloquea el registro que lee (y
    /// solo ese, no la tabla para el resto de la transacción), para que dos sesiones que
    /// proponen a la vez no se queden con el mismo hueco.
    /// </summary>
    procedure ReservarHueco(prm_Almacen: Code[10]; prm_Bin: Code[20]; prm_Para: Text): Boolean
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        rUbicacionSGA.ReadIsolation := IsolationLevel::UpdLock;
        if not rUbicacionSGA.Get(prm_Almacen, prm_Bin) then
            exit(false);
        if not rUbicacionSGA.Reservar(prm_Para) then
            exit(false);

        LiberarReservas(prm_Para, prm_Bin);
        exit(true);
    end;

    /// <summary>
    /// Error si el hueco está reservado para otra entrada. Para cuando el operario elige el
    /// hueco a mano: si lo puede usar, queda reservado para él.
    /// </summary>
    procedure TestReservarHueco(prm_Almacen: Code[10]; prm_Bin: Code[20]; prm_Para: Text)
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        if ReservarHueco(prm_Almacen, prm_Bin, prm_Para) then
            exit;
        if rUbicacionSGA.Get(prm_Almacen, prm_Bin) then
            rUbicacionSGA.ErrorReservada();
    end;

    /// <summary>
    /// Suelta los huecos reservados para prm_Para en esta sesión, menos prm_Salvo. Se usa al
    /// cambiar de hueco, al ubicar y al cerrar la pantalla.
    /// </summary>
    procedure LiberarReservas(prm_Para: Text; prm_Salvo: Code[20])
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        rConfig: Record "Config. SGA";
    begin
        if prm_Para = '' then
            exit;

        rUbicacionSGA.SetCurrentKey("Reservada Por", "Sesion Reserva", "Reservada Para");
        rUbicacionSGA.SetRange("Reservada Por", rConfig.UsuarioActual());
        rUbicacionSGA.SetRange("Sesion Reserva", SessionId());
        rUbicacionSGA.SetRange("Reservada Para", CopyStr(prm_Para, 1, MaxStrLen(rUbicacionSGA."Reservada Para")));
        if prm_Salvo <> '' then
            rUbicacionSGA.SetFilter("Cod. Bin", '<>%1', prm_Salvo);
        if rUbicacionSGA.FindSet(true) then
            repeat
                rUbicacionSGA.LiberarReserva();
            until rUbicacionSGA.Next() = 0;
    end;

    /// <summary>
    /// Suelta a mano la reserva de las ubicaciones, sea de quien sea: para cuando una pantalla
    /// se ha quedado sin cerrar bien y su hueco sigue reservado. Devuelve cuántas ha soltado.
    /// </summary>
    procedure LiberarReservasSeleccion(var prm_Ubicaciones: Record "Ubicacion SGA") liberadas: Integer
    var
        rUbicacionSGA: Record "Ubicacion SGA";
    begin
        rUbicacionSGA.Copy(prm_Ubicaciones);
        rUbicacionSGA.SetFilter("Reservada Por", '<>%1', '');
        if rUbicacionSGA.FindSet(true) then
            repeat
                rUbicacionSGA.LiberarReserva();
                liberadas += 1;
            until rUbicacionSGA.Next() = 0;
    end;

    var
        // Cursores de ProponerHuecoPaleRuta (SiguienteHuecoRuta), uno por tipo y grupo de zonas:
        // HuecoRuta, el hueco que acaba de dar; UltimoHuecoRuta, el último que dio cada cursor;
        // HuecosRutaAgotados, los que ya no tienen más.
        HuecoRuta: Record "Ubicacion SGA";
        // Reserva de zonas (CargarZonasProducto): las zonas reservadas del almacén AlmacenZonas y,
        // de ellas, ZonasProducto, las que admiten el producto ProductoZonas.
        TempZonaReservada: Record "Zona SGA" temporary;
        cUM: Codeunit "Unidades Producto SGA";
        UltimoHuecoRuta: Dictionary of [Text, Code[20]];
        HuecosRutaAgotados: List of [Text];
        ZonasProducto: List of [Code[10]];
        AlmacenZonas: Code[10];
        ProductoZonas: Code[20];
        // Para quién se propone (FijarReserva): sus propias reservas no cuentan como ocupadas.
        ParaReserva: Text;
        // Zona a la que ProponerEnZona limita la propuesta mientras dura; en blanco, todas.
        ZonaDestino: Code[10];
        // Tipo al que ProponerEnPicking limita la propuesta mientras dura; en blanco, almacenamiento
        // y luego picking.
        TipoForzado: Enum "Tipo Ubicacion SGA";
        // Orden de tipos de TipoPorOrden: picking antes que almacenamiento (FijarPickingPrimero).
        PickingPrimero: Boolean;
        // Ubicaciones de picking que puede ocupar cada producto (FijarPickingPrimero); 0, sin
        // límite. PickingCompleto: si el producto de la propuesta en curso ya las ocupa.
        MaxPickingProducto: Integer;
        PickingCompleto: Boolean;
        // Fondos de pasillo al final (FijarFondosAlFinal) y si la pasada en curso es la de los
        // fondos (FiltrarCandidatas).
        FondosAlFinal: Boolean;
        SoloFondos: Boolean;
        // Si cada zona ya leída está bloqueada (EsUtilizable), para toda la instancia.
        ZonasBloqueadas: Dictionary of [Text, Boolean];
}
