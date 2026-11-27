namespace AntonioNadal.SGA;

using Microsoft.Inventory.Location;

/// <summary>
/// Page Mapa 3D Almacen SGA (ID 51122).
/// Mapa del almacén en tres vistas: 3D (cada ubicación es un bloque colocado según su
/// pasillo, estantería y altura), planta (desde arriba) y frente de un pasillo. Se colorea
/// por estado, rotación ABC o caducidad, y se busca un producto o una ubicación.
///
/// El dibujo lo hace el control add-in "Mapa 3D SGA"; esta página se limita a decidir qué
/// ubicaciones entran y a atender el clic sobre un bloque.
///
/// Se reconstruye cada vez que se abre o se cambia un filtro, así que refleja siempre las
/// estanterías que hay en ese momento: si se añaden o se quitan, aparece solo.
/// </summary>
page 51122 "Mapa 3D Almacen SGA"
{
    Caption = 'Mapa 3D de almacén SGA';
    PageType = Card;
    UsageCategory = Tasks;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    SaveValues = false;
    AboutTitle = 'Mapa 3D de almacén';
    AboutText = 'Dibuja el almacén en tres vistas: 3D, planta (desde arriba) y frente de un pasillo, que es la de trabajo. Colorea por estado, rotación ABC o caducidad, y busca un producto o una ubicación. Arrastre una ubicación con contenido y suéltela sobre otra para trasladar su mercancía; pulse una ubicación para ver qué contiene.';

    layout
    {
        area(Content)
        {
            group(Filtros)
            {
                Caption = 'Qué se dibuja';

                field(FiltroAlmacen; FiltroAlmacen)
                {
                    Caption = 'Almacén';
                    ToolTip = 'Almacén que se quiere ver.';
                    ApplicationArea = All;
                    TableRelation = Location;

                    trigger OnValidate()
                    begin
                        // Las zonas son de cada almacén.
                        FiltroZona := '';
                        Refrescar(false);
                    end;
                }
                field(FiltroZona; FiltroZona)
                {
                    Caption = 'Zona';
                    ToolTip = 'Zona que se quiere ver por separado. En blanco dibuja todas las del almacén. Los traslados arrastrando solo se hacen dentro de una misma zona.';
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        rZona: Record "Zona SGA";
                    begin
                        exit(rZona.BuscarZona(FiltroAlmacen, Text));
                    end;

                    trigger OnValidate()
                    var
                        rZona: Record "Zona SGA";
                    begin
                        if FiltroZona <> '' then
                            rZona.Get(FiltroAlmacen, FiltroZona);
                        Refrescar(false);
                    end;
                }
                field(FiltroPasillo; FiltroPasillo)
                {
                    Caption = 'Pasillo';
                    ToolTip = 'Pasillo concreto. En blanco (0) dibuja todos los del almacén.';
                    ApplicationArea = All;
                    BlankZero = true;
                    MinValue = 0;
                    MaxValue = 999;

                    trigger OnValidate()
                    begin
                        Refrescar(false);
                    end;
                }
                field(Resumen; Resumen)
                {
                    Caption = 'Resumen';
                    ToolTip = 'Cuántas ubicaciones tiene el almacén (o la zona elegida) y cómo están de ocupadas. No cambia al aislar un pasillo.';
                    ApplicationArea = All;
                    Editable = false;
                    MultiLine = true;
                }
            }
            usercontrol(Lienzo; "Mapa 3D SGA")
            {
                ApplicationArea = All;

                trigger ControlListo()
                begin
                    // El lienzo ya está montado: hasta ahora no había dónde pintar.
                    ControlPreparado := true;
                    Refrescar(false);
                end;

                trigger CeldaPulsada(prm_CodBin: Text)
                var
                    rContenido: Record "Contenido Ubicacion SGA";
                    cContenido: Codeunit "Gestion Contenido SGA";
                begin
                    cContenido.MostrarContenidoUbicacion(FiltroAlmacen, CopyStr(prm_CodBin, 1, MaxStrLen(rContenido."Cod. Bin")));
                end;

                trigger TrasladoSolicitado(prm_Origen: Text; prm_Destino: Text)
                begin
                    Trasladar(CopyStr(prm_Origen, 1, 20), CopyStr(prm_Destino, 1, 20));
                end;

                trigger VaciarSolicitado(prm_CodBin: Text)
                var
                    rContenido: Record "Contenido Ubicacion SGA";
                    cContenido: Codeunit "Gestion Contenido SGA";
                begin
                    // Clic derecho en un bloque: todo queda sin ubicar y el mapa se repinta sin
                    // perder la vista.
                    rContenido.FiltrarUbicacion(FiltroAlmacen, CopyStr(prm_CodBin, 1, MaxStrLen(rContenido."Cod. Bin")));
                    if cContenido.DesubicarConDialogo(rContenido) > 0 then
                        Refrescar(true);
                end;

                trigger PasilloSeleccionado(prm_Pasillo: Text)
                var
                    anterior: Integer;
                begin
                    // El lienzo ya ha aislado el pasillo por su cuenta, así que aquí solo se
                    // acompaña el filtro de la página: no se vuelve a dibujar, que tiraría
                    // el giro y el zoom que el operario tenga puestos. En blanco, todos.
                    anterior := FiltroPasillo;
                    if not Evaluate(FiltroPasillo, prm_Pasillo) then
                        FiltroPasillo := 0;
                    // Si el lienzo solo tenía un pasillo (se dibujó con el filtro puesto) y ahora
                    // se piden todos, hay que leer el almacén entero: el lienzo no los tiene.
                    if (FiltroPasillo = 0) and (anterior <> 0) then begin
                        Refrescar(false);
                        exit;
                    end;
                    CurrPage.Update(false);
                end;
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
                ToolTip = 'Vuelve a leer las ubicaciones y redibuja el mapa.';
                ApplicationArea = All;
                Image = Refresh;

                trigger OnAction()
                begin
                    // Todo de nuevo, también lo que se guarda entre repintados (clases ABC y fichas).
                    Clear(cMapa);
                    Refrescar(false);
                end;
            }
            action(VerRejilla)
            {
                Caption = 'Ver como rejilla';
                ToolTip = 'Abre el mapa plano, con una fila por altura y una columna por hueco.';
                ApplicationArea = All;
                Image = Map;
                RunObject = page "Mapa Almacen SGA";
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Proceso';

                actionref(Actualizar_Promoted; Actualizar)
                {
                }
            }
        }
    }

    var
        // Una instancia mientras la página está abierta: guarda las clases ABC ya leídas, y
        // repintar tras un traslado no las vuelve a calcular.
        cMapa: Codeunit "Gestion Mapa SGA";
        FiltroAlmacen: Code[10];
        FiltroZona: Code[10];
        FiltroPasillo: Integer;
        Resumen: Text;
        ControlPreparado: Boolean;
        Preparada: Boolean;
        // Cálculo ABC con el que se colorea por clase; 0, el último del almacén.
        NoCalculoABC: Integer;
        CriterioInicial: Text;
        BusquedaInicial: Text;

    trigger OnOpenPage()
    var
        rConfig: Record "Config. SGA";
    begin
        rConfig.ObtenerConfig();
        if FiltroAlmacen = '' then
            FiltroAlmacen := rConfig."Almacen por Defecto";
        if not Preparada then
            FiltroZona := rConfig."Zona por Defecto";
        // No se dibuja aquí: hay que esperar a que el lienzo avise de que está montado.
    end;

    /// <summary>
    /// Abre el mapa de un almacén entero coloreado por un criterio ('estado', 'posicion', 'abc'
    /// o 'caducidad'), con las clases ABC del cálculo prm_NoCalculoABC (0 = el último) y un
    /// producto ya buscado. Lo usa el análisis ABC para ver en qué huecos (A, B o C por su
    /// posición) está un producto en el cálculo que se está mirando.
    /// </summary>
    procedure Preparar(prm_Almacen: Code[10]; prm_NoCalculoABC: Integer; prm_Criterio: Text; prm_Busqueda: Text)
    begin
        FiltroAlmacen := prm_Almacen;
        FiltroZona := '';
        NoCalculoABC := prm_NoCalculoABC;
        CriterioInicial := prm_Criterio;
        BusquedaInicial := prm_Busqueda;
        Preparada := true;
    end;

    /// <summary>
    /// Vuelve a leer las ubicaciones y el resumen. Con prm_ConservarVista (tras trasladar o
    /// vaciar) el lienzo repinta sin perder el giro, el zoom ni el pasillo del operario.
    /// </summary>
    local procedure Refrescar(prm_ConservarVista: Boolean)
    var
        datos: Text;
        IndiqueAlmacenLbl: Label 'Indique un almacén para dibujar el mapa.';
    begin
        if not ControlPreparado then
            exit;

        datos := cMapa.DatosMapa3D(FiltroAlmacen, FiltroZona, FiltroPasillo, NoCalculoABC, Resumen);
        // Antes que las ubicaciones: el desplegable se monta al recibirlas. Se lee en cada
        // refresco para que un grupo nuevo salga sin cerrar el mapa.
        CurrPage.Lienzo.FijarGruposIIEE(cMapa.GruposIIEEJson());
        if prm_ConservarVista then
            CurrPage.Lienzo.Actualizar(datos)
        else
            CurrPage.Lienzo.Dibujar(datos);
        if Preparada then begin
            CurrPage.Lienzo.Preparar(CriterioInicial, BusquedaInicial);
            Preparada := false;
        end;
        if FiltroAlmacen = '' then
            Resumen := IndiqueAlmacenLbl;
        CurrPage.Update(false);
    end;

    /// <summary>
    /// Traslado pedido arrastrando en el mapa. Si el origen tiene varias líneas (productos o
    /// lotes), se pregunta cuál; luego el diálogo de traslado sale con origen y destino puestos
    /// y el operario confirma la cantidad. Registra Cod. "Gestion Contenido SGA", como siempre.
    /// Solo dentro de una misma zona: entre zonas se traslada desde Contenido de ubicaciones.
    /// </summary>
    local procedure Trasladar(prm_Origen: Code[20]; prm_Destino: Code[20])
    var
        rContenido: Record "Contenido Ubicacion SGA";
        rUbicacionSGA: Record "Ubicacion SGA";
        cContenido: Codeunit "Gestion Contenido SGA";
        cUbicaciones: Codeunit "Gestion Ubicaciones SGA";
        pContenido: Page "Contenido Ubicaciones SGA";
        destino: Code[20];
        SinContenidoTrasladarErr: Label 'La ubicación %1 no tiene contenido que trasladar.', Comment = '%1 = ubicación';
        TrasladadoMsg: Label 'Trasladado de %1 a %2.', Comment = '%1 = origen, %2 = destino';
        TrasladoMapa3DLbl: Label 'Traslado desde el mapa 3D';
    begin
        // Desde el mapa solo dentro de la zona del origen.
        cUbicaciones.TestUbicacionEnZona(FiltroAlmacen, prm_Destino, rUbicacionSGA.ZonaDe(FiltroAlmacen, prm_Origen));

        rContenido.FiltrarUbicacion(FiltroAlmacen, prm_Origen);
        if not rContenido.FindSet() then
            Error(SinContenidoTrasladarErr, prm_Origen);

        // Con más de una línea, el operario elige cuál; con una, es esa: Next sin más líneas
        // deja el registro en la que ya está leída.
        if rContenido.Next() <> 0 then begin
            pContenido.SetTableView(rContenido);
            pContenido.LookupMode(true);
            if pContenido.RunModal() <> Action::LookupOK then
                exit;
            pContenido.GetRecord(rContenido);
        end;

        // El operario puede cambiar en el diálogo el destino del arrastre: el mensaje lleva el elegido.
        destino := prm_Destino;
        if not cContenido.TrasladarConDialogo(rContenido, destino, TrasladoMapa3DLbl, true) then
            exit;

        Refrescar(true);
        Message(TrasladadoMsg, prm_Origen, destino);
    end;
}
