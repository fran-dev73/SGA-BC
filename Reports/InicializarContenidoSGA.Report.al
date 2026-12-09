namespace AntonioNadal.SGA;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;
using System.Utilities;

/// <summary>
/// Report Inicializar Contenido SGA (ID 51107).
/// Lo contrario de la carga inicial: deja el almacén sin nada ubicado, borrando el contenido,
/// los movimientos de ubicación y las órdenes de picking sin terminar. Con "Eliminar también
/// las ubicaciones" borra además todos los huecos del almacén, para volver a
/// generarlos; si no, las ubicaciones se quedan. Aquí solo se piden las opciones; el trabajo lo
/// hacen Inicializar de Cod. "Gestion Contenido SGA" y EliminarUbicaciones de Cod. "Gestion
/// Ubicaciones SGA".
///
/// No toca el stock de BC. Solo para preparar y repetir pruebas: fuera de un sandbox da error
/// (Config. SGA.ComprobarEntornoPruebas), y solo se lanza desde Configuración SGA, donde la
/// acción no se ve en producción.
/// </summary>
report 51107 "Inicializar Contenido SGA"
{
    Caption = 'Inicializar contenido SGA';
    ProcessingOnly = true;

    dataset
    {
        // El dataitem solo sirve para que el usuario filtre productos; se recorre en el codeunit.
        dataitem(Producto; Item)
        {
            RequestFilterFields = "No.", "Item Category Code", "Inventory Posting Group";

            trigger OnPreDataItem()
            begin
                Ejecutar();
                CurrReport.Break();
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Opciones)
                {
                    Caption = 'Opciones';

                    field(Almacen; codAlmacen)
                    {
                        Caption = 'Almacén';
                        ToolTip = 'Almacén que se deja sin nada ubicado. Con filtro de productos, solo esos productos.';
                        ApplicationArea = All;
                        TableRelation = Location;
                        ShowMandatory = true;
                    }
                    field(EliminarUbicaciones; blnEliminarUbicaciones)
                    {
                        Caption = 'Eliminar también las ubicaciones';
                        ToolTip = 'Borra además todas las ubicaciones del almacén (la ficha SGA y la ubicación de BC), para volver a generarlas. Solo sin filtro de productos. Las que tienen stock o documentos de almacén pendientes en BC no se pueden borrar y se quedan.';
                        ApplicationArea = All;
                    }
                }
            }
        }

        trigger OnOpenPage()
        var
            rConfig: Record "Config. SGA";
        begin
            codAlmacen := rConfig.AlmacenODefecto(codAlmacen);
        end;
    }

    var
        codAlmacen: Code[10];
        blnEliminarUbicaciones: Boolean;

    local procedure Ejecutar()
    var
        rConfig: Record "Config. SGA";
        rUbicacionSGA: Record "Ubicacion SGA";
        cContenido: Codeunit "Gestion Contenido SGA";
        cUbicaciones: Codeunit "Gestion Ubicaciones SGA";
        cConfirmMgt: Codeunit "Confirm Management";
        alcance: Text;
        texto: Text;
        eliminadas: Integer;
        reabrir: Boolean;
        InicializarQst: Label 'Se va a borrar el contenido de las ubicaciones del almacén %1 (%2), todos sus movimientos de ubicación y las órdenes de picking sin terminar. Las ubicaciones y el stock de BC no cambian. No se puede deshacer.', Comment = '%1 = almacén, %2 = qué productos';
        EliminarUbicacionesQst: Label 'Se va a borrar todo lo del almacén %1 en SGA: el contenido de las ubicaciones, todos sus movimientos, las órdenes de picking sin terminar y las propias ubicaciones. El stock de BC no cambia. No se puede deshacer.', Comment = '%1 = almacén';
        ReabrirCargaTxt: Label 'La carga inicial, cerrada en el movimiento %1, vuelve a quedar abierta: se puede repetir desde la carga inicial de contenido.', Comment = '%1 = nº de movimiento de producto del cierre';
        ContinuarQst: Label '\\¿Desea continuar?';
        EliminarConFiltroErr: Label 'Para eliminar las ubicaciones quite el filtro de productos: se borra el almacén entero.';
        TodosProductosLbl: Label 'todos los productos';
        ProcesoFinalizadoMsg: Label 'Proceso finalizado.';
        UbicacionesEliminadasMsg: Label 'Proceso finalizado. Ubicaciones eliminadas: %1.', Comment = '%1 = cuántas';
        CargaReabiertaMsg: Label '\La carga inicial vuelve a estar abierta.';
    begin
        rConfig.ComprobarEntornoPruebas();
        alcance := Producto.GetFilters();
        if blnEliminarUbicaciones and (alcance <> '') then
            Error(EliminarConFiltroErr);

        // El almacén entero se deja como antes de la carga: también se reabre. Con filtro de
        // productos, esos productos vuelven a Pendiente de ubicar y el cierre se queda.
        rConfig.ObtenerConfig();
        reabrir := (alcance = '') and (rConfig."Ult. Mov. Carga Inicial" <> 0);

        if GuiAllowed() then begin
            if alcance = '' then
                alcance := TodosProductosLbl;
            if blnEliminarUbicaciones then
                texto := StrSubstNo(EliminarUbicacionesQst, codAlmacen)
            else
                texto := StrSubstNo(InicializarQst, codAlmacen, alcance);
            if reabrir then
                texto += ' ' + StrSubstNo(ReabrirCargaTxt, rConfig."Ult. Mov. Carga Inicial");
            if not cConfirmMgt.GetResponseOrDefault(texto + ContinuarQst, false) then
                exit;
        end;

        cContenido.Inicializar(codAlmacen, Producto.GetView());
        if blnEliminarUbicaciones then begin
            rUbicacionSGA.SetRange("Cod. Almacen", codAlmacen);
            eliminadas := cUbicaciones.EliminarUbicaciones(rUbicacionSGA);
        end;
        if reabrir then
            rConfig.ReabrirCargaInicial();

        if not GuiAllowed() then
            exit;
        if blnEliminarUbicaciones then
            texto := StrSubstNo(UbicacionesEliminadasMsg, eliminadas)
        else
            texto := ProcesoFinalizadoMsg;
        if reabrir then
            texto += CargaReabiertaMsg;
        Message(texto);
    end;
}
