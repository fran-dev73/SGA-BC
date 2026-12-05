namespace AntonioNadal.SGA;

using System.Threading;

/// <summary>
/// Codeunit Arranque SGA (ID 51116).
/// Deja la empresa lista para trabajar con SGA en una base nueva (la de producción), sin dar de
/// alta nada a mano: comprueba la configuración mínima y crea lo que SGA necesita para funcionar
/// solo. Se lanza al cerrar la carga inicial (Config. SGA.CerrarCargaInicial), que es el
/// arranque real, y con Preparar SGA de la configuración para rehacerlo. Se puede repetir: crea
/// lo que falta y no duplica nada.
///
/// Hoy prepara las tareas de la cola de proyectos, en la categoría SGA:
///   - Reposiciones SGA: cada hora de 7:00 a 20:00, de lunes a viernes. Junto con la reposición
///     al quedarse a cero un hueco de picking, es lo que repone el picking.
///   - Análisis ABC SGA: los lunes a las 3:00.
/// Lo que se cree en SGA y haga falta preparar en la base nueva se añade aquí.
/// </summary>
codeunit 51116 "Arranque SGA"
{
    /// <summary>
    /// Prepara SGA en la empresa y devuelve qué ha hecho, para enseñarlo. Error si falta la
    /// configuración mínima: almacén por defecto y numeración de las órdenes.
    /// </summary>
    procedure PrepararSGA() resumen: Text
    var
        rConfig: Record "Config. SGA";
        rCategoria: Record "Job Queue Category";
        ReposicionesLbl: Label 'Planificar reposiciones SGA';
        AnalisisABCLbl: Label 'Análisis ABC SGA';
        CategoriaLbl: Label 'Tareas de SGA';
    begin
        rConfig.ObtenerConfig();
        rConfig.TestField("Almacen por Defecto");
        rConfig.TestField("Nos. Orden SGA");

        rCategoria.InsertRec(CategoriaTok, CategoriaLbl);
        resumen := PrepararTarea(Codeunit::"Reposiciones SGA", ReposicionesLbl, 60, 070000T, 200000T, false);
        resumen += '\' + PrepararTarea(Codeunit::"Analisis ABC SGA", AnalisisABCLbl, 0, 030000T, 0T, true);
    end;

    /// <summary>
    /// Deja en marcha la tarea recurrente de la cola que lanza la codeunit. Si no existe, la crea:
    /// cada prm_Minutos entre prm_Desde y prm_Hasta de lunes a viernes o, con prm_SoloLunes, una
    /// vez los lunes a prm_Desde. Si existe, respeta su programación (la pueden haber cambiado) y
    /// solo la pone en marcha si estaba parada. Devuelve qué ha hecho.
    /// </summary>
    local procedure PrepararTarea(prm_Codeunit: Integer; prm_Descripcion: Text; prm_Minutos: Integer; prm_Desde: Time; prm_Hasta: Time; prm_SoloLunes: Boolean): Text
    var
        rTarea: Record "Job Queue Entry";
        CreadaTxt: Label '%1: creada y en marcha.', Comment = '%1 = tarea';
        EnMarchaTxt: Label '%1: ya estaba en marcha.', Comment = '%1 = tarea';
        ReiniciadaTxt: Label '%1: ya existía y estaba parada; se ha puesto en marcha con su programación.', Comment = '%1 = tarea';
    begin
        rTarea.SetRange("Object Type to Run", rTarea."Object Type to Run"::Codeunit);
        rTarea.SetRange("Object ID to Run", prm_Codeunit);
        if rTarea.FindFirst() then begin
            if rTarea.Status in [rTarea.Status::Ready, rTarea.Status::"In Process"] then
                exit(StrSubstNo(EnMarchaTxt, rTarea.Description));
            rTarea.Restart();
            exit(StrSubstNo(ReiniciadaTxt, rTarea.Description));
        end;

        // Recurrente todos los días; se quitan los que no tocan.
        rTarea.InitRecurringJob(prm_Minutos);
        rTarea."Object Type to Run" := rTarea."Object Type to Run"::Codeunit;
        rTarea."Object ID to Run" := prm_Codeunit;
        rTarea.Description := CopyStr(prm_Descripcion, 1, MaxStrLen(rTarea.Description));
        rTarea."Job Queue Category Code" := CategoriaTok;
        rTarea."Starting Time" := prm_Desde;
        rTarea."Ending Time" := prm_Hasta;
        rTarea."Run on Saturdays" := false;
        rTarea."Run on Sundays" := false;
        if prm_SoloLunes then begin
            rTarea."Run on Tuesdays" := false;
            rTarea."Run on Wednesdays" := false;
            rTarea."Run on Thursdays" := false;
            rTarea."Run on Fridays" := false;
        end;
        // Como el Poner en marcha estándar: comprueba permisos, da el ID y la deja preparada.
        rTarea.CheckRequiredPermissions();
        Codeunit.Run(Codeunit::"Job Queue - Enqueue", rTarea);
        exit(StrSubstNo(CreadaTxt, rTarea.Description));
    end;

    var
        CategoriaTok: Label 'SGA', Locked = true;
}
