namespace AntonioNadal.SGA;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;

/// <summary>
/// Table Zona SGA (ID 51100).
/// Agrupación lógica de ubicaciones dentro de un almacén (cámara, almacenamiento, picking...).
/// Una zona se bloquea entera o es una playa (sin ubicaciones), acota los traslados
/// arrastrando en el mapa y se puede reservar a unos productos (por clase de artículo y texto
/// de la descripción).
/// </summary>
table 51100 "Zona SGA"
{
    Caption = 'Zona SGA';
    DataClassification = ToBeClassified;
    LookupPageId = "Zonas SGA";
    DrillDownPageId = "Zonas SGA";

    fields
    {
        field(10; "Cod. Almacen"; Code[10])
        {
            Caption = 'Cód. almacén';
            DataClassification = ToBeClassified;
            TableRelation = Location;
            NotBlank = true;
        }
        field(20; Code; Code[10])
        {
            Caption = 'Código';
            DataClassification = ToBeClassified;
            NotBlank = true;
        }
        field(30; Descripcion; Text[50])
        {
            Caption = 'Descripción';
            DataClassification = ToBeClassified;
        }
        field(90; Bloqueada; Boolean)
        {
            Caption = 'Bloqueada';
            DataClassification = ToBeClassified;
            ToolTip = 'Bloquea todas las ubicaciones de la zona: no se proponen ni admiten movimientos y salen como bloqueadas.';

            trigger OnValidate()
            var
                cUbicaciones: Codeunit "Gestion Ubicaciones SGA";
            begin
                // El estado de cada ubicación lee de la base de datos si su zona está bloqueada
                // (EsUtilizable): se guarda la zona antes. Una zona aún sin insertar no tiene
                // ubicaciones.
                if Modify() then
                    cUbicaciones.RecalcularEstados("Cod. Almacen", Code);
            end;
        }
        field(95; Playa; Boolean)
        {
            Caption = 'Playa';
            DataClassification = ToBeClassified;
            ToolTip = 'La zona es una playa: donde se dejan los pedidos preparados. No lleva ubicaciones. Las órdenes de picking de venta nacen con la playa por defecto de la configuración y se cambian con Cambiar playa.';

            trigger OnValidate()
            var
                rUbicacionSGA: Record "Ubicacion SGA";
                PlayaConUbicacionesErr: Label 'La zona %1 tiene ubicaciones: una playa no lleva ubicaciones. Páselas a otra zona antes de marcarla como playa.', Comment = '%1 = zona';
            begin
                if not Playa then
                    exit;
                rUbicacionSGA.SetRange("Cod. Almacen", "Cod. Almacen");
                rUbicacionSGA.SetRange("Cod. Zona SGA", Code);
                if not rUbicacionSGA.IsEmpty() then
                    Error(PlayaConUbicacionesErr, Code);
            end;
        }
        field(96; "Clase Articulo Reservada"; Option)
        {
            Caption = 'Reservada a clase de artículo';
            DataClassification = ToBeClassified;
            OptionMembers = " ","Mat. Prima",Granel,"Prod. Propio","Prod. Externo";
            OptionCaption = ' ,Mat. prima,Granel,Prod. propio,Prod. externo';
            ToolTip = 'Reserva la zona a los productos de esta clase (campo "Clase de artículo" de la ficha del producto). La zona solo recibe los productos de la clase, y esos productos solo se proponen en las zonas reservadas a ellos. En blanco, cualquier clase. Para separar externos con y sin precinto, Prod. externo y el texto en "Reservada a descripción con".';

            trigger OnValidate()
            begin
                if "Clase Articulo Reservada" <> "Clase Articulo Reservada"::"Prod. Externo" then
                    TestDescripcionSoloExternos();
            end;
        }
        field(97; "Descripcion Reservada"; Text[100])
        {
            Caption = 'Reservada a descripción con';
            DataClassification = ToBeClassified;
            ToolTip = 'Solo para productos externos: exige "Reservada a clase de artículo" = Prod. externo. Reserva la zona a los productos externos cuya descripción contiene este texto, sin distinguir mayúsculas: (NAC) con precinto, (SP) sin precinto. Varios textos separados por | valen cualquiera de ellos: (SP)|(EXP). A los productos propios no se les mira nunca la descripción. En blanco, cualquier descripción.';

            trigger OnValidate()
            begin
                if "Clase Articulo Reservada" <> "Clase Articulo Reservada"::"Prod. Externo" then
                    TestDescripcionSoloExternos();
            end;
        }
        field(100; "No. Ubicaciones"; Integer)
        {
            Caption = 'Nº ubicaciones';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = count("Ubicacion SGA" where("Cod. Almacen" = field("Cod. Almacen"),
                                                      "Cod. Zona SGA" = field(Code)));
        }
    }

    keys
    {
        key(PK; "Cod. Almacen", Code)
        {
            Clustered = true;
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; Code, Descripcion)
        {
        }
    }

    trigger OnDelete()
    var
        rUbicacionSGA: Record "Ubicacion SGA";
        ZonaConUbicacionesErr: Label 'No se puede eliminar la zona %1 porque tiene ubicaciones asignadas.', Comment = '%1 = zona';
    begin
        rUbicacionSGA.SetRange("Cod. Almacen", "Cod. Almacen");
        rUbicacionSGA.SetRange("Cod. Zona SGA", Code);
        if not rUbicacionSGA.IsEmpty() then
            Error(ZonaConUbicacionesErr, Code);
    end;

    /// <summary>
    /// Para quien mete ubicaciones en una zona: error si la zona es una playa, que no lleva
    /// ubicaciones. Sin zona o con una zona que no existe no hace nada.
    /// </summary>
    procedure ComprobarAdmiteUbicaciones(prm_Almacen: Code[10]; prm_Zona: Code[10])
    var
        rZona: Record "Zona SGA";
        PlayaSinUbicacionesErr: Label 'La zona %1 es una playa y no lleva ubicaciones.', Comment = '%1 = zona';
    begin
        if prm_Zona = '' then
            exit;
        rZona.SetLoadFields(Playa);
        if rZona.Get(prm_Almacen, prm_Zona) then
            if rZona.Playa then
                Error(PlayaSinUbicacionesErr, prm_Zona);
    end;

    /// <summary>
    /// Si la zona está reservada a unos productos: tiene clase de artículo o texto de
    /// descripción (AdmiteProducto).
    /// </summary>
    procedure ReservadaAProductos(): Boolean
    begin
        exit(("Clase Articulo Reservada" <> "Clase Articulo Reservada"::" ") or ("Descripcion Reservada" <> ''));
    end;

    /// <summary>
    /// El texto de descripción ((NAC) con precinto, (SP) sin precinto) solo distingue productos
    /// externos: error si la zona tiene texto y su clase no es Prod. externo. Así una zona con
    /// texto nunca recoge productos propios, que llevan esos textos sin que signifiquen nada.
    /// </summary>
    local procedure TestDescripcionSoloExternos()
    var
        DescripcionSoloExternosErr: Label 'El texto de descripción (como (NAC) o (SP)) solo se aplica a productos externos. En la zona %1, ponga "Reservada a clase de artículo" = Prod. externo o deje el texto en blanco.', Comment = '%1 = zona';
    begin
        if "Descripcion Reservada" <> '' then
            Error(DescripcionSoloExternosErr, Code);
    end;

    /// <summary>
    /// Si el producto cumple la reserva de la zona: su "Clase de articulo" es la reservada y su
    /// descripción contiene alguno de los textos reservados (separados por |), cada condición
    /// solo si está puesta. El texto solo lo lleva una zona de Prod. externo
    /// (TestDescripcionSoloExternos): a un producto propio no se le mira la descripción. prm_Item
    /// trae leídos Description y "Clase de articulo". Qué hace SGA con esto lo decide Cod.
    /// "Gestion Ubicaciones SGA" (CargarZonasProducto).
    /// </summary>
    procedure AdmiteProducto(var prm_Item: Record Item): Boolean
    var
        Texto: Text;
        DescripcionProducto: Text;
    begin
        if "Clase Articulo Reservada" <> "Clase Articulo Reservada"::" " then
            if "Clase Articulo Reservada" - 1 <> prm_Item."Clase de articulo" then
                exit(false);
        if "Descripcion Reservada" = '' then
            exit(true);
        // El texto de la descripción solo vale para productos externos.
        if prm_Item."Clase de articulo" <> prm_Item."Clase de articulo"::"Prod. Externo" then
            exit(false);
        DescripcionProducto := UpperCase(prm_Item.Description);
        foreach Texto in "Descripcion Reservada".Split('|') do
            if Texto.Trim() <> '' then
                if StrPos(DescripcionProducto, UpperCase(Texto.Trim())) > 0 then
                    exit(true);
        exit(false);
    end;

    /// <summary>
    /// Lista de las zonas de un almacén para el OnLookup de un campo de zona que no es de
    /// tabla. Deja en prm_Text la elegida; false si se cancela.
    /// </summary>
    procedure BuscarZona(prm_Almacen: Code[10]; var prm_Text: Text): Boolean
    var
        rZona: Record "Zona SGA";
    begin
        rZona.SetRange("Cod. Almacen", prm_Almacen);
        if Page.RunModal(0, rZona) <> Action::LookupOK then
            exit(false);
        prm_Text := rZona.Code;
        exit(true);
    end;

    /// <summary>
    /// Como BuscarZona, pero se pueden marcar varias: deja en prm_Text el filtro de BC con las
    /// marcadas (A|B); false si se cancela.
    /// </summary>
    procedure BuscarZonas(prm_Almacen: Code[10]; var prm_Text: Text): Boolean
    var
        rZona: Record "Zona SGA";
        pZonas: Page "Zonas SGA";
    begin
        rZona.SetRange("Cod. Almacen", prm_Almacen);
        pZonas.SetTableView(rZona);
        pZonas.LookupMode(true);
        if pZonas.RunModal() <> Action::LookupOK then
            exit(false);
        prm_Text := pZonas.GetSelectionFilter();
        exit(true);
    end;
}
