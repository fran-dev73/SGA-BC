namespace AntonioNadal.SGA;

/// <summary>
/// Page API Zonas SGA (ID 51137).
/// Zonas de SGA en solo lectura para clientes externos (servidor MCP de Business Central,
/// informes): /api/ht/sga/v1.0/companies({id})/zonasSGA.
/// </summary>
page 51137 "API Zonas SGA"
{
    PageType = API;
    APIPublisher = 'ht';
    APIGroup = 'sga';
    APIVersion = 'v1.0';
    EntityName = 'zonaSGA';
    EntitySetName = 'zonasSGA';
    EntityCaption = 'Zona SGA';
    EntitySetCaption = 'Zonas SGA';
    Caption = 'API Zonas SGA';
    SourceTable = "Zona SGA";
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
                field(codigo; Rec.Code)
                {
                    Caption = 'Código';
                }
                field(descripcion; Rec.Descripcion)
                {
                    Caption = 'Descripción';
                }
                field(bloqueada; Rec.Bloqueada)
                {
                    Caption = 'Bloqueada';
                }
                field(playa; Rec.Playa)
                {
                    Caption = 'Playa';
                }
                field(claseArticuloReservada; Rec."Clase Articulo Reservada")
                {
                    Caption = 'Clase artículo reservada';
                }
                field(descripcionReservada; Rec."Descripcion Reservada")
                {
                    Caption = 'Reservada a descripción con';
                }
                field(numeroUbicaciones; Rec."No. Ubicaciones")
                {
                    Caption = 'Nº ubicaciones';
                }
            }
        }
    }
}
