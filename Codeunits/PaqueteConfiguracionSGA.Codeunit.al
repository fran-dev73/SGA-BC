namespace AntonioNadal.SGA;

using System.IO;

/// <summary>
/// Codeunit Paquete Configuracion SGA (ID 51115).
/// Crea o rehace el paquete de configuración estándar de BC con la configuración de SGA, para
/// llevarla de una base a otra (de un sandbox de pruebas a la definitiva) con las pantallas
/// estándar de paquetes: exportar, importar y aplicar.
///
/// Lleva, en este orden, zonas, ubicaciones (solo su configuración) y la configuración SGA. Deja
/// fuera lo que es de cada base: el estado y las reservas de las ubicaciones (se recalculan) y el
/// corte de la carga inicial (la base nueva empieza sin cerrar). Los valores se copian tal cual,
/// sin validar campo a campo: en el origen ya eran válidos.
/// </summary>
codeunit 51115 "Paquete Configuracion SGA"
{
    var
        PaqueteTok: Label 'SGA', Locked = true;

    /// <summary>
    /// Crea o rehace el paquete y lo abre. Rehacerlo deja las tablas y los campos de ahora,
    /// aunque se hayan añadido campos de configuración desde la última vez.
    /// </summary>
    procedure CrearPaquete()
    var
        rPaquete: Record "Config. Package";
        rUbicacion: Record "Ubicacion SGA";
        rConfig: Record "Config. SGA";
        NombrePaqueteLbl: Label 'Configuración SGA: zonas, ubicaciones y configuración';
    begin
        if rPaquete.Get(PaqueteTok) then
            rPaquete.Delete(true);
        rPaquete.Init();
        rPaquete.Code := PaqueteTok;
        rPaquete."Package Name" := CopyStr(NombrePaqueteLbl, 1, MaxStrLen(rPaquete."Package Name"));
        rPaquete."Exclude Config. Tables" := true;
        rPaquete.Insert(true);

        AnadirTabla(Database::"Zona SGA", 1);
        AnadirTabla(Database::"Ubicacion SGA", 2);
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Estado SGA"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("% Ocupacion"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Fecha Ultimo Movimiento"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Cantidad Base"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Reservada Para"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Reservada Por"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Fecha Reserva"));
        QuitarCampo(Database::"Ubicacion SGA", rUbicacion.FieldNo("Sesion Reserva"));
        AnadirTabla(Database::"Config. SGA", 3);
        QuitarCampo(Database::"Config. SGA", rConfig.FieldNo("Ult. Mov. Carga Inicial"));

        rPaquete.Get(PaqueteTok);
        Page.Run(Page::"Config. Package Card", rPaquete);
    end;

    /// <summary>
    /// Añade la tabla al paquete con su orden de aplicación. Al insertarla, BC le pone todos sus
    /// campos normales; aquí se dejan sin validar.
    /// </summary>
    local procedure AnadirTabla(prm_Tabla: Integer; prm_Orden: Integer)
    var
        rTabla: Record "Config. Package Table";
        rCampo: Record "Config. Package Field";
    begin
        rTabla.Init();
        rTabla."Package Code" := PaqueteTok;
        rTabla."Table ID" := prm_Tabla;
        rTabla."Processing Order" := prm_Orden;
        rTabla.Insert(true);

        rCampo.SetRange("Package Code", PaqueteTok);
        rCampo.SetRange("Table ID", prm_Tabla);
        rCampo.SetRange("Primary Key", false);
        rCampo.ModifyAll("Validate Field", false);
    end;

    local procedure QuitarCampo(prm_Tabla: Integer; prm_Campo: Integer)
    var
        rCampo: Record "Config. Package Field";
    begin
        if not rCampo.Get(PaqueteTok, prm_Tabla, prm_Campo) then
            exit;
        rCampo."Include Field" := false;
        rCampo."Validate Field" := false;
        rCampo.Modify();
    end;
}
