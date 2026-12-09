namespace AntonioNadal.SGA;

using AntonioNadal.Produccion;
using Microsoft.Assembly.Document;
using Microsoft.Foundation.NoSeries;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Tracking;
using Microsoft.Inventory.Transfer;
using Microsoft.Purchases.Document;
using Microsoft.Sales.Document;
using System.Security.AccessControl;
using System.Security.User;

/// <summary>
/// PermissionSet SGA (ID 51100).
/// Permisos de los objetos de SGA. Se mantiene aparte de "PermissionSet-AN" para que
/// todo el módulo viva en su propia carpeta y se pueda asignar por separado al personal
/// de almacén.
/// </summary>
permissionset 51100 "PermissionSet-SGA"
{
    Assignable = true;
    Caption = 'PermissionSet-SGA';

    Permissions = table "Zona SGA" = X,
        tabledata "Zona SGA" = RIMD,
        table "Ubicacion SGA" = X,
        tabledata "Ubicacion SGA" = RIMD,
        table "Contenido Ubicacion SGA" = X,
        tabledata "Contenido Ubicacion SGA" = RIMD,
        table "Movimiento Ubicacion SGA" = X,
        tabledata "Movimiento Ubicacion SGA" = RIMD,
        table "Config. SGA" = X,
        tabledata "Config. SGA" = RIMD,
        table "Cue SGA" = X,
        tabledata "Cue SGA" = RIMD,
        table "Buffer Mapa SGA" = X,
        table "Buffer Conciliacion SGA" = X,
        tabledata "Buffer Conciliacion SGA" = RIMD,
        table "Linea Ubicacion SGA" = X,
        codeunit "Carga Inicial SGA" = X,
        codeunit "Paquete Configuracion SGA" = X,
        page "Resultado Carga Inicial SGA" = X,
        table "Orden Picking SGA" = X,
        tabledata "Orden Picking SGA" = RIMD,
        table "Linea Orden Picking SGA" = X,
        tabledata "Linea Orden Picking SGA" = RIMD,
        // Enviar a SGA lee el pedido y sus productos y numera las órdenes con su serie.
        tabledata "Sales Header" = R,
        tabledata Item = R,
        tabledata "No. Series" = R,
        tabledata "No. Series Line" = RM,
        // Al terminar un picking se escribe en el pedido: cantidad a enviar y seguimiento por lote.
        tabledata "Sales Line" = RM,
        tabledata "Reservation Entry" = RIMD,
        // La simulación del paso a lotes mira si hay compras, traspasos o ensamblados abiertos.
        tabledata "Purchase Line" = R,
        tabledata "Transfer Line" = R,
        tabledata "Assembly Header" = R,
        tabledata "Assembly Line" = R,
        // Para saber si el usuario es responsable de picking y elegir a quién se asigna una orden.
        tabledata "User Setup" = R,
        tabledata User = R,
        // Imprimir y ubicar anota en la tarea las etiquetas impresas y prepara los datos de la etiqueta.
        tabledata "Tareas Produccion" = RM,
        tabledata "Datos Reports Temporales" = RIMD,
        codeunit "Gestion Contenido SGA" = X,
        codeunit "Gestion Ubicaciones SGA" = X,
        codeunit "Gestion Mapa SGA" = X,
        codeunit "Consulta Stock SGA" = X,
        codeunit "Gestion Picking SGA" = X,
        codeunit "Enviar Pedido SGA" = X,
        codeunit "Consulta Ubicaciones SGA" = X,
        codeunit "Gestion Entradas SGA" = X,
        codeunit "Unidades Producto SGA" = X,
        codeunit "Ventana Progreso SGA" = X,
        codeunit "Reposiciones SGA" = X,
        codeunit "Arranque SGA" = X,
        codeunit "Paso a Lotes SGA" = X,
        codeunit "Prueba Entrada Manual SGA" = X,
        page "Simulacion Paso Lotes SGA" = X,
        codeunit "Lote BC Ensamblado SGA" = X,
        page "Reposiciones SGA" = X,
        page "Huecos Picking Vacios SGA" = X,
        table "Calculo ABC SGA" = X,
        tabledata "Calculo ABC SGA" = RIMD,
        table "Clasificacion ABC SGA" = X,
        tabledata "Clasificacion ABC SGA" = RIMD,
        // El análisis ABC lee las ventas de los movimientos de producto.
        tabledata "Item Ledger Entry" = R,
        codeunit "Analisis ABC SGA" = X,
        page "Analisis ABC SGA" = X,
        page "Calculos ABC SGA" = X,
        page "Ubicaciones SGA" = X,
        page "Ficha Ubicacion SGA" = X,
        page "Contenido Ubicacion Subpag" = X,
        page "Contenido Ubicaciones SGA" = X,
        page "Movs. Ubicacion SGA" = X,
        page "Zonas SGA" = X,
        page "Config. SGA" = X,
        page "Mapa Almacen SGA" = X,
        page "Mapa 3D Almacen SGA" = X,
        page "Consulta Ubic. Producto SGA" = X,
        page "Ubicaciones Producto FactBox" = X,
        page "Movs. Ubicacion FactBox" = X,
        page "Cue SGA" = X,
        page "Rol Center Almacen SGA" = X,
        page "Conciliacion SGA" = X,
        page "Mover Contenido SGA" = X,
        page "Recontar Contenido SGA" = X,
        page "Ubicar Producto SGA" = X,
        page "Pendiente Ubicar SGA" = X,
        page "Plan Ubicacion SGA Subpag" = X,
        page "Ubicar Entradas SGA" = X,
        page "Ubicar Palets Linea SGA" = X,
        page "Cambiar Ubicaciones SGA" = X,
        page "Ordenes Picking SGA" = X,
        // Quién puede asignar lo decide "Responsable picking SGA" en Configuración de usuarios.
        page "Asignar Ordenes Picking SGA" = X,
        page "Ficha Orden Picking SGA" = X,
        page "Lineas Orden Picking Subpag" = X,
        page "Preparar Picking SGA" = X,
        page "Alta Stock PDA SGA" = X,
        page "Rol Center Preparador SGA" = X,
        page "Cue Preparador SGA" = X,
        page "Lineas Picking SGA" = X,
        // Consulta en solo lectura desde fuera (servidor MCP de Business Central, informes).
        page "API Zonas SGA" = X,
        page "API Ubicaciones SGA" = X,
        page "API Contenido Ubicaciones SGA" = X,
        codeunit "Codigos Barras SGA" = X,
        report "Generar Ubicaciones SGA" = X,
        report "Sincronizar Ubicaciones SGA" = X,
        report "Carga Inicial Contenido SGA" = X,
        report "Conciliacion SGA vs Stock" = X,
        report "Etiquetas Ubicaciones SGA" = X;
}
