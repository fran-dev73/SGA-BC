namespace AntonioNadal.SGA;

/// <summary>
/// Page API Ubicaciones SGA (ID 51138).
/// Ubicaciones de SGA en solo lectura para clientes externos (servidor MCP de Business Central,
/// informes): configuración, estado y ocupación de cada una.
/// /api/ht/sga/v1.0/companies({id})/ubicacionesSGA.
/// </summary>
page 51138 "API Ubicaciones SGA"
{
    PageType = API;
    APIPublisher = 'ht';
    APIGroup = 'sga';
    APIVersion = 'v1.0';
    EntityName = 'ubicacionSGA';
    EntitySetName = 'ubicacionesSGA';
    EntityCaption = 'Ubicación SGA';
    EntitySetCaption = 'Ubicaciones SGA';
    Caption = 'API Ubicaciones SGA';
    SourceTable = "Ubicacion SGA";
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
                field(codigo; Rec."Cod. Bin")
                {
                    Caption = 'Código';
                }
                field(descripcion; Rec.Descripcion)
                {
                    Caption = 'Descripción';
                }
                field(zona; Rec."Cod. Zona SGA")
                {
                    Caption = 'Zona';
                }
                field(tipoUbicacion; Rec."Tipo Ubicacion")
                {
                    Caption = 'Tipo ubicación';
                }
                field(secuenciaPicking; Rec."Secuencia Picking")
                {
                    Caption = 'Secuencia picking';
                }
                field(capacidadPales; Rec."Capacidad Uds.")
                {
                    Caption = 'Capacidad (palés)';
                }
                field(controlCapacidad; Rec."Control Capacidad")
                {
                    Caption = 'Control capacidad';
                }
                field(bloqueada; Rec.Bloqueada)
                {
                    Caption = 'Bloqueada';
                }
                field(motivoBloqueo; Rec."Motivo Bloqueo")
                {
                    Caption = 'Motivo bloqueo';
                }
                field(permiteMezclaProducto; Rec."Permite Mezcla Producto")
                {
                    Caption = 'Permite mezcla producto';
                }
                field(permiteMezclaLote; Rec."Permite Mezcla Lote")
                {
                    Caption = 'Permite mezcla lote';
                }
                field(fondo; Rec.Fondo)
                {
                    Caption = 'Fondo';
                }
                field(productoFijo; Rec."Producto Fijo")
                {
                    Caption = 'Producto fijo';
                }
                field(estado; Rec."Estado SGA")
                {
                    Caption = 'Estado';
                }
                field(porcentajeOcupacion; Rec."% Ocupacion")
                {
                    Caption = '% ocupación';
                }
                field(cantidadBase; Rec."Cantidad Base")
                {
                    Caption = 'Cantidad (UM base)';
                }
                field(lineasContenido; Rec."Lineas Contenido")
                {
                    Caption = 'Líneas contenido';
                }
                field(fechaUltimoMovimiento; Rec."Fecha Ultimo Movimiento")
                {
                    Caption = 'Fecha último movimiento';
                }
                field(reservadaPara; Rec."Reservada Para")
                {
                    Caption = 'Reservada para';
                }
            }
        }
    }
}
