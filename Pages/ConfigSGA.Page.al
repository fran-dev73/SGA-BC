namespace AntonioNadal.SGA;

/// <summary>
/// Page Config. SGA (ID 51106).
/// Configuración del módulo: ubicaciones por defecto de cada flujo, estrategias de los
/// motores y control de capacidad.
/// </summary>
page 51106 "Config. SGA"
{
    Caption = 'Configuración SGA';
    PageType = Card;
    SourceTable = "Config. SGA";
    UsageCategory = Administration;
    ApplicationArea = All;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';

                field("Almacen por Defecto"; Rec."Almacen por Defecto")
                {
                    ApplicationArea = All;
                }
                field("Zona por Defecto"; Rec."Zona por Defecto")
                {
                    ApplicationArea = All;
                }
                field("Ult. Mov. Carga Inicial"; Rec."Ult. Mov. Carga Inicial")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
            group(UbicacionesFlujo)
            {
                Caption = 'Ubicaciones por flujo';

                field("Ubic. Ajustes"; Rec."Ubic. Ajustes")
                {
                    ApplicationArea = All;
                }
                field("Playa por Defecto"; Rec."Playa por Defecto")
                {
                    ApplicationArea = All;
                }
            }
            group(Estrategias)
            {
                Caption = 'Estrategias';

                field("Estrategia Ubicacion"; Rec."Estrategia Ubicacion")
                {
                    ApplicationArea = All;
                }
                field("Estrategia Ubic. Ensamblados"; Rec."Estrategia Ubic. Ensamblados")
                {
                    ApplicationArea = All;
                }
                field("Estrategia Ubic. Compras"; Rec."Estrategia Ubic. Compras")
                {
                    ApplicationArea = All;
                }
                field("Estrategia Picking"; Rec."Estrategia Picking")
                {
                    ApplicationArea = All;
                }
                field("Dias Aviso Caducidad"; Rec."Dias Aviso Caducidad")
                {
                    ApplicationArea = All;
                }
            }
            group(AnalisisABC)
            {
                Caption = 'Análisis ABC';
                InstructionalText = 'Los productos se ordenan de más a menos palés salidos y se van sumando. Los cortes son porcentajes acumulados: A va del 0 % al corte de la A, B del corte de la A al de la B, y C del corte de la B al 100 %.';

                field("Dias Analisis ABC"; Rec."Dias Analisis ABC")
                {
                    ApplicationArea = All;
                }
                field("Corte ABC Clase A"; Rec."Corte ABC Clase A")
                {
                    ApplicationArea = All;
                }
                field("Corte ABC Clase B"; Rec."Corte ABC Clase B")
                {
                    ApplicationArea = All;
                }
                field(DistribucionABC; Rec.DistribucionABC())
                {
                    Caption = 'Distribución de los palés salidos';
                    ToolTip = 'Qué parte de los palés salidos mueve cada clase con los cortes de arriba.';
                    ApplicationArea = All;
                    Editable = false;
                }
            }
            group(Controles)
            {
                Caption = 'Controles';

                field("Control Capacidad"; Rec."Control Capacidad")
                {
                    ApplicationArea = All;
                }
                field("Permitir Cantidad Negativa"; Rec."Permitir Cantidad Negativa")
                {
                    ApplicationArea = All;
                }
                field("Exigir Confirmar Ubicacion"; Rec."Exigir Confirmar Ubicacion")
                {
                    ApplicationArea = All;
                }
                field("Permitir Desvio Ubicacion"; Rec."Permitir Desvio Ubicacion")
                {
                    ApplicationArea = All;
                }
                field("Exigir Asignacion Picking"; Rec."Exigir Asignacion Picking")
                {
                    ApplicationArea = All;
                }
            }
            group(Numeracion)
            {
                Caption = 'Numeración';

                field("Nos. Orden SGA"; Rec."Nos. Orden SGA")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            // Pasos de la puesta en marcha, en el orden en que se hacen. Config. SGA
            // (ComprobarCargaAbierta, ComprobarContenidoCargado) da error si se salta el orden.
            group(PuestaEnMarcha)
            {
                Caption = 'Puesta en marcha';

                action(GenerarUbicaciones)
                {
                    Caption = 'Generar ubicaciones';
                    ToolTip = 'Crea las ubicaciones que falten en un rango de pasillos, estanterías y alturas, con su zona, tipo y capacidad. Las que ya existen no se tocan.';
                    ApplicationArea = All;
                    Image = CreateForm;
                    RunObject = report "Generar Ubicaciones SGA";
                }
                action(InicializarContenido)
                {
                    Caption = 'Inicializar contenido';
                    ToolTip = 'Deja el almacén sin nada ubicado: borra el contenido, los movimientos de ubicación y las órdenes de picking sin terminar. Las ubicaciones se conservan. Sirve para repetir la carga inicial desde cero: con el almacén entero (sin filtro de productos) vuelve a abrir la carga inicial si estaba cerrada.';
                    ApplicationArea = All;
                    Visible = EntornoPruebas;
                    Image = Delete;
                    RunObject = report "Inicializar Contenido SGA";
                }
                action(CargaInicial)
                {
                    Caption = 'Carga inicial de contenido';
                    ToolTip = 'Ubica el stock actual en los huecos para arrancar el módulo.';
                    ApplicationArea = All;
                    Visible = EntornoPruebas;
                    Image = Import;
                    RunObject = report "Carga Inicial Contenido SGA";
                }
                // Solo para las pruebas del paso a lotes: se borra al terminarlas.
                action(PrepararPruebaEntradaManual)
                {
                    Caption = 'Preparar prueba de entrada manual';
                    ToolTip = 'Solo en entornos de prueba. Tras la carga inicial, deja el contenido de SGA como si se hubiera hecho la entrada manual: lotes inventados en lo que no tiene lote y diferencias con BC en una muestra de productos. El stock de BC no cambia.';
                    ApplicationArea = All;
                    Visible = EntornoPruebas;
                    Image = TestFile;

                    trigger OnAction()
                    var
                        cPrueba: Codeunit "Prueba Entrada Manual SGA";
                        resumen: Text;
                    begin
                        resumen := cPrueba.Preparar();
                        if resumen <> '' then
                            Message(resumen);
                    end;
                }
                action(SimularPasoLotes)
                {
                    Caption = 'Simular paso a lotes';
                    ToolTip = 'Enseña, sin registrar nada, qué pasaría al pasar los productos de SGA a lotes de BC a partir de lo contado en SGA: stock de BC, lo contado, la diferencia, los lotes que se crearían y lo que impide pasar cada producto.';
                    ApplicationArea = All;
                    Image = Simulate;
                    RunObject = page "Simulacion Paso Lotes SGA";
                }
                action(CerrarCargaInicial)
                {
                    Caption = 'Cerrar carga inicial';
                    ToolTip = 'Da la carga inicial por terminada, se haya hecho con el proceso o a mano. Las recepciones, los ensamblados y las tareas de producción registrados hasta ahora no vuelven a salir para ubicar; lo que siga sin ubicar queda en Pendiente de ubicar.';
                    ApplicationArea = All;
                    Image = Close;

                    trigger OnAction()
                    begin
                        Rec.CerrarCargaInicial();
                    end;
                }
                action(PrepararSGA)
                {
                    Caption = 'Preparar SGA';
                    ToolTip = 'Comprueba la configuración mínima y pone en marcha las tareas de SGA de la cola de proyectos (reposiciones y análisis ABC). Cerrar carga inicial ya lo hace; úselo para rehacerlo si se ha borrado o parado alguna tarea. Lo que ya existe no se duplica.';
                    ApplicationArea = All;
                    Image = Setup;

                    trigger OnAction()
                    var
                        cArranque: Codeunit "Arranque SGA";
                    begin
                        Message(cArranque.PrepararSGA());
                    end;
                }
            }
            action(RecalcularUbicaciones)
            {
                Caption = 'Recalcular ubicaciones';
                ToolTip = 'Recalcula el estado y la ocupación de las ubicaciones y, si se marca, reconstruye el contenido desde los movimientos.';
                ApplicationArea = All;
                Image = Refresh;
                RunObject = report "Sincronizar Ubicaciones SGA";
            }
            action(PaqueteConfiguracion)
            {
                Caption = 'Crear paquete de configuración SGA';
                ToolTip = 'Crea o rehace el paquete de configuración SGA con las zonas, las ubicaciones (sin su estado ni reservas) y esta configuración (sin el corte de la carga inicial), y lo abre. Desde él se exporta, y en la otra base se importa y se aplica con las pantallas estándar de paquetes.';
                ApplicationArea = All;
                Image = Export;

                trigger OnAction()
                var
                    cPaquete: Codeunit "Paquete Configuracion SGA";
                begin
                    cPaquete.CrearPaquete();
                end;
            }
        }
        area(Navigation)
        {
            action(VerUbicaciones)
            {
                Caption = 'Ubicaciones SGA';
                ToolTip = 'Abre la lista de ubicaciones.';
                ApplicationArea = All;
                Image = BinContent;
                RunObject = page "Ubicaciones SGA";
            }
            action(VerZonas)
            {
                Caption = 'Zonas';
                ToolTip = 'Abre el mantenimiento de zonas.';
                ApplicationArea = All;
                Image = Warehouse;
                RunObject = page "Zonas SGA";
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Proceso';

                actionref(GenerarUbicaciones_Promoted; GenerarUbicaciones)
                {
                }
                actionref(InicializarContenido_Promoted; InicializarContenido)
                {
                }
                actionref(CargaInicial_Promoted; CargaInicial)
                {
                }
                actionref(PrepararPruebaEntradaManual_Promoted; PrepararPruebaEntradaManual)
                {
                }
                actionref(SimularPasoLotes_Promoted; SimularPasoLotes)
                {
                }
                actionref(CerrarCargaInicial_Promoted; CerrarCargaInicial)
                {
                }
                actionref(PrepararSGA_Promoted; PrepararSGA)
                {
                }
                actionref(RecalcularUbicaciones_Promoted; RecalcularUbicaciones)
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.ObtenerConfig();
        EntornoPruebas := Rec.EsEntornoPruebas();
    end;

    var
        EntornoPruebas: Boolean;
}
