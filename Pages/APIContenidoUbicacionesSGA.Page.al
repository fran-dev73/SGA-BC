namespace AntonioNadal.SGA;

/// <summary>
/// Page API Contenido Ubicaciones SGA (ID 51139).
/// Qué hay en cada ubicación de SGA (producto, lote, palé y cantidades), en solo lectura para
/// clientes externos (servidor MCP de Business Central, informes).
/// /api/ht/sga/v1.0/companies({id})/contenidoUbicacionesSGA.
/// </summary>
page 51139 "API Contenido Ubicaciones SGA"
{
    PageType = API;
    APIPublisher = 'ht';
    APIGroup = 'sga';
    APIVersion = 'v1.0';
    EntityName = 'contenidoUbicacionSGA';
    EntitySetName = 'contenidoUbicacionesSGA';
    EntityCaption = 'Contenido ubicación SGA';
    EntitySetCaption = 'Contenido ubicaciones SGA';
    Caption = 'API Contenido Ubicaciones SGA';
    SourceTable = "Contenido Ubicacion SGA";
    ODataKeyFields = SystemId;
    Editable = false;
    DataAccessIntent = ReadOnly;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(id; Rec.SystemId)
                {
                    Caption = 'Id';
                }
                field(almacen; Rec."Cod. Almacen")
                {
                    Caption = 'Almacén';
                }
                field(ubicacion; Rec."Cod. Bin")
                {
                    Caption = 'Ubicación';
                }
                field(zona; Rec."Cod. Zona SGA")
                {
                    Caption = 'Zona';
                }
                field(tipoUbicacion; Rec."Tipo Ubicacion")
                {
                    Caption = 'Tipo ubicación';
                }
                field(producto; Rec."No. Producto")
                {
                    Caption = 'Producto';
                }
                field(descripcion; Rec.Descripcion)
                {
                    Caption = 'Descripción';
                }
                field(lote; Rec."No. Lote")
                {
                    Caption = 'Lote';
                }
                field(sscc; Rec.SSCC)
                {
                    Caption = 'SSCC';
                }
                field(unidadMedida; Rec."Cod. Unidad Medida")
                {
                    Caption = 'Unidad medida';
                }
                field(cantidadBase; Rec."Cantidad Base")
                {
                    Caption = 'Cantidad (UM base)';
                }
                field(cantidadReservada; Rec."Cantidad Reservada")
                {
                    Caption = 'Cantidad reservada';
                }
                field(cantidadDisponible; Rec."Cantidad Disponible")
                {
                    Caption = 'Cantidad disponible';
                }
                field(fechaCaducidad; Rec."Fecha Caducidad")
                {
                    Caption = 'Fecha caducidad';
                }
                field(fechaEntrada; Rec."Fecha Entrada")
                {
                    Caption = 'Fecha entrada';
                }
                field(bloqueado; Rec.Bloqueado)
                {
                    Caption = 'Bloqueado';
                }
                field(motivoBloqueo; Rec."Motivo Bloqueo")
                {
                    Caption = 'Motivo bloqueo';
                }
            }
        }
    }
}
