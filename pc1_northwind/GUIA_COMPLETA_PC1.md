# Practica Calificada N°1
# Migracion Northwind SQL Server On-Premise → Azure Data Lake Gen2
## Guia Completa Paso a Paso

**Autor:** Edgardo Solis Cornelio
**Fecha:** Marzo 2026

---

## Requisitos Previos

- Cuenta de Azure con suscripcion activa
- Azure CLI instalado (o usar Azure Cloud Shell)
- SQL Server Management Studio (SSMS) o Azure Data Studio
- Navegador web para Azure Portal
- **SQL Server instalado localmente** (con base de datos Northwind cargada)
- **Conexion a internet estable** (para el Self-Hosted Integration Runtime)

---

# FASE 1: Creacion de Infraestructura

## Paso 1.1: Configurar Variables

Abrir Azure Cloud Shell (PowerShell) o terminal local con Azure CLI.

```powershell
# Variables de configuracion
$resourceGroup = "rg-northwind-lake"
$location = "eastus"
$storageName = "stnorthwindlake$(Get-Random -Maximum 99999)"
$adfName = "adf-northwind-$(Get-Random -Maximum 9999)"
```

## Paso 1.2: Crear Resource Group

```powershell
az group create `
  --name $resourceGroup `
  --location $location
```

## Paso 1.3: Crear Storage Account con Data Lake Gen2

```powershell
az storage account create `
  --name $storageName `
  --resource-group $resourceGroup `
  --location $location `
  --sku Standard_LRS `
  --kind StorageV2 `
  --enable-hierarchical-namespace true `
  --access-tier Hot

# Obtener clave de acceso
$storageKey = az storage account keys list `
  --resource-group $resourceGroup `
  --account-name $storageName `
  --query "[0].value" `
  --output tsv

Write-Host "Storage Account: $storageName"
Write-Host "Storage Key: $storageKey"
```

## Paso 1.4: Crear Contenedores y Directorios (Arquitectura Medallion)

```powershell
# Crear contenedor RAW
az storage fs create `
  --name raw `
  --account-name $storageName `
  --account-key $storageKey

# Crear contenedor CURATED
az storage fs create `
  --name curated `
  --account-name $storageName `
  --account-key $storageKey

# Crear directorios en RAW
az storage fs directory create `
  --name customers `
  --file-system raw `
  --account-name $storageName `
  --account-key $storageKey

az storage fs directory create `
  --name orders `
  --file-system raw `
  --account-name $storageName `
  --account-key $storageKey

az storage fs directory create `
  --name order_details `
  --file-system raw `
  --account-name $storageName `
  --account-key $storageKey

# Crear directorios en CURATED
az storage fs directory create `
  --name customers_clean `
  --file-system curated `
  --account-name $storageName `
  --account-key $storageKey

az storage fs directory create `
  --name orders_clean `
  --file-system curated `
  --account-name $storageName `
  --account-key $storageKey

az storage fs directory create `
  --name order_details_clean `
  --file-system curated `
  --account-name $storageName `
  --account-key $storageKey

az storage fs directory create `
  --name analytics `
  --file-system curated `
  --account-name $storageName `
  --account-key $storageKey

# Crear directorio staging para Data Flows
az storage fs directory create `
  --name staging `
  --file-system raw `
  --account-name $storageName `
  --account-key $storageKey
```

## Paso 1.5: Crear Azure Data Factory

```powershell
az datafactory create `
  --resource-group $resourceGroup `
  --factory-name $adfName `
  --location $location

Write-Host "Data Factory creado: $adfName"
```

## Paso 1.6: Instalar Self-Hosted Integration Runtime

El Self-Hosted IR permite que Azure Data Factory se conecte a tu SQL Server local.

### En Azure Data Factory Studio:

1. Abrir Azure Portal → Data Factory → **Launch Studio**
2. Ir a **Manage** (icono de herramientas) → **Integration runtimes** → **+ New**
3. Seleccionar **Azure, Self-Hosted** → **Continue**
4. Seleccionar **Self-Hosted** → **Continue**
5. Configurar:
   - Name: `IR_OnPremise`
   - Description: `Conexion a SQL Server local`
6. Click **Create**
7. Aparecera una pantalla con **dos opciones de instalacion**:
   - **Option 1: Express setup** → Click en el link para descargar e instalar automaticamente
   - **Option 2: Manual setup** → Copiar la **Key 1** para usarla despues

### Instalacion en tu PC:

**Opcion rapida (Express Setup):**
1. Click en **"Click here to launch the express setup for this computer"**
2. Se descarga un ejecutable, ejecutarlo
3. Se instala y registra automaticamente
4. Esperar a que el estado cambie a **"Running"** (punto verde)

**Opcion manual:**
1. Descargar el instalador desde el link proporcionado
2. Instalar el Microsoft Integration Runtime
3. Al abrir, pegar la **Key 1** que copiaste
4. Click **Register** → **Finish**
5. Verificar que el estado sea **"Connected"**

### Verificar en Data Factory:
1. Volver a **Manage** → **Integration runtimes**
2. El IR `IR_OnPremise` debe mostrar estado **"Running"** con punto verde

> **IMPORTANTE:** Tu PC debe estar **encendida y conectada a internet** mientras el pipeline se ejecuta. Si apagas la PC, el pipeline no podra conectarse a tu SQL Server local.

## Paso 1.7: Datos de Conexion

Todos los valores necesarios ya estan disponibles en las variables de tu sesion de PowerShell (`$storageName`, `$storageKey`, `$adfName`).

Si cierras la sesion de Cloud Shell, puedes recuperarlos con:

```powershell
# Recuperar nombre del storage account
az storage account list --resource-group rg-northwind-lake --query "[0].name" --output tsv

# Recuperar clave
az storage account keys list --resource-group rg-northwind-lake --account-name TU_STORAGE_NAME --query "[0].value" --output tsv

# Recuperar nombre del Data Factory
az datafactory list --resource-group rg-northwind-lake --query "[0].name" --output tsv
```

---

# FASE 2: Verificar Datos Northwind en SQL Server Local

> **NOTA:** La base de datos Northwind ya fue instalada previamente desde un archivo .sql con todos sus datos.
> Solo se requiere verificar que las tablas necesarias existan y tengan datos.

Conectarse a tu SQL Server local usando SSMS:
- Server: `localhost` o `NOMBRE-PC\SQLEXPRESS` (segun tu instalacion)
- Authentication: SQL Authentication

## Paso 2.1: Crear Tabla Customers

```sql
CREATE TABLE dbo.Customers (
    CustomerID   NCHAR(5)       NOT NULL PRIMARY KEY,
    CompanyName  NVARCHAR(40)   NOT NULL,
    ContactName  NVARCHAR(30)   NULL,
    ContactTitle NVARCHAR(30)   NULL,
    Address      NVARCHAR(60)   NULL,
    City         NVARCHAR(15)   NULL,
    Region       NVARCHAR(15)   NULL,
    PostalCode   NVARCHAR(10)   NULL,
    Country      NVARCHAR(15)   NULL,
    Phone        NVARCHAR(24)   NULL,
    Fax          NVARCHAR(24)   NULL
);
```

## Paso 2.2: Insertar Datos en Customers

```sql
INSERT INTO dbo.Customers VALUES
('ALFKI','Alfreds Futterkiste','Maria Anders','Sales Representative','Obere Str. 57','Berlin',NULL,'12209','Germany','030-0074321','030-0076545'),
('ANATR','Ana Trujillo Emparedados','Ana Trujillo','Owner','Avda. de la Constitucion 2222','Mexico D.F.',NULL,'05021','Mexico','(5) 555-4729','(5) 555-3745'),
('ANTON','Antonio Moreno Taqueria','Antonio Moreno','Owner','Mataderos 2312','Mexico D.F.',NULL,'05023','Mexico','(5) 555-3932',NULL),
('AROUT','Around the Horn','Thomas Hardy','Sales Representative','120 Hanover Sq.','London',NULL,'WA1 1DP','UK','(171) 555-7788','(171) 555-6750'),
('BERGS','Berglunds snabbkop','Christina Berglund','Order Administrator','Berguvsvagen 8','Lulea',NULL,'S-958 22','Sweden','0921-12 34 65','0921-12 34 67'),
('BLAUS','Blauer See Delikatessen','Hanna Moos','Sales Representative','Forsterstr. 57','Mannheim',NULL,'68306','Germany','0621-08460','0621-08924'),
('BLONP','Blondesddsl pere et fils','Frederique Citeaux','Marketing Manager','24, place Kleber','Strasbourg',NULL,'67000','France','88.60.15.31','88.60.15.32'),
('BOLID','Bolido Comidas preparadas','Martin Sommer','Owner','C/ Araquil, 67','Madrid',NULL,'28023','Spain','(91) 555 22 82','(91) 555 91 99'),
('BONAP','Bon app''','Laurence Lebihan','Owner','12, rue des Bouchers','Marseille',NULL,'13008','France','91.24.45.40','91.24.45.41'),
('BOTTM','Bottom-Dollar Markets','Elizabeth Lincoln','Accounting Manager','23 Tsawassen Blvd.','Tsawassen','BC','T2F 8M4','Canada','(604) 555-4729','(604) 555-3745'),
('BSBEV','B''s Beverages','Victoria Ashworth','Sales Representative','Fauntleroy Circus','London',NULL,'EC2 5NT','UK','(171) 555-1212',NULL),
('CACTU','Cactus Comidas para llevar','Patricio Simpson','Sales Agent','Cerrito 333','Buenos Aires',NULL,'1010','Argentina','(1) 135-5555','(1) 135-4892'),
('CENTC','Centro comercial Moctezuma','Francisco Chang','Marketing Manager','Sierras de Granada 9993','Mexico D.F.',NULL,'05022','Mexico','(5) 555-3392','(5) 555-7293'),
('CHOPS','Chop-suey Chinese','Yang Wang','Owner','Hauptstr. 29','Bern',NULL,'3012','Switzerland','0452-076545',NULL),
('COMMI','Comercio Mineiro','Pedro Afonso','Sales Associate','Av. dos Lusiadas, 23','Sao Paulo','SP','05432-043','Brazil','(11) 555-7647',NULL),
('CONSH','Consolidated Holdings','Elizabeth Brown','Sales Representative','Berkeley Gardens 12 Brewery','London',NULL,'WX1 6LT','UK','(171) 555-2282','(171) 555-9199'),
('DRACD','Drachenblut Delikatessen','Sven Ottlieb','Order Administrator','Walserweg 21','Aachen',NULL,'52066','Germany','0241-039123','0241-059428'),
('DUMON','Du monde entier','Janine Labrune','Owner','67, rue des Cinquante Otages','Nantes',NULL,'44000','France','40.67.88.88','40.67.89.89'),
('EASTC','Eastern Connection','Ann Devon','Sales Agent','35 King George','London',NULL,'WX3 6FW','UK','(171) 555-0297','(171) 555-3373'),
('ERNSH','Ernst Handel','Roland Mendel','Sales Manager','Kirchgasse 6','Graz',NULL,'8010','Austria','7675-3425','7675-3426'),
('FAMIA','Familia Arquibaldo','Aria Cruz','Marketing Assistant','Rua Oros, 92','Sao Paulo','SP','05442-030','Brazil','(11) 555-9857',NULL),
('FISSA','FISSA Fabrica Inter.','Diego Roel','Accounting Manager','C/ Moralzarzal, 86','Madrid',NULL,'28034','Spain','(91) 555 94 44','(91) 555 55 93'),
('FOLIG','Folies gourmandes','Martine Rance','Assistant Sales Agent','184, chaussee de Tournai','Lille',NULL,'59000','France','20.16.10.16','20.16.10.17'),
('FRANK','Frankenversand','Peter Franken','Marketing Manager','Berliner Platz 43','Munchen',NULL,'80805','Germany','089-0877310','089-0877451'),
('FRANR','France restauration','Carine Schmitt','Marketing Manager','54, rue Royale','Nantes',NULL,'44000','France','40.32.21.21','40.32.21.20'),
('FRANS','Franchi S.p.A.','Paolo Accorti','Sales Representative','Via Monte Bianco 34','Torino',NULL,'10100','Italy','011-4988260','011-4988261'),
('FURIB','Furia Bacalhau e Frutos do Mar','Lino Rodriguez','Sales Manager','Jardim das rosas n. 32','Lisboa',NULL,'1675','Portugal','(1) 354-2534','(1) 354-2535'),
('GALED','Galeria del gastronomo','Eduardo Saavedra','Marketing Manager','Rambla de Cataluna, 23','Barcelona',NULL,'08022','Spain','(93) 203 4560','(93) 203 4561'),
('GODOS','Godos Cocina Tipica','Jose Pedro Freyre','Sales Manager','C/ Romero, 33','Sevilla',NULL,'41101','Spain','(95) 555 82 82',NULL),
('GOURL','Gourmet Lanchonetes','Andre Fonseca','Sales Associate','Av. Brasil, 442','Campinas','SP','04876-786','Brazil','(11) 555-9482',NULL);
```

## Paso 2.3: Crear Tabla Orders

```sql
CREATE TABLE dbo.Orders (
    OrderID        INT          NOT NULL PRIMARY KEY,
    CustomerID     NCHAR(5)     NULL,
    EmployeeID     INT          NULL,
    OrderDate      DATETIME     NULL,
    RequiredDate   DATETIME     NULL,
    ShippedDate    DATETIME     NULL,
    ShipVia        INT          NULL,
    Freight        MONEY        NULL,
    ShipName       NVARCHAR(40) NULL,
    ShipAddress    NVARCHAR(60) NULL,
    ShipCity       NVARCHAR(15) NULL,
    ShipRegion     NVARCHAR(15) NULL,
    ShipPostalCode NVARCHAR(10) NULL,
    ShipCountry    NVARCHAR(15) NULL
);
```

## Paso 2.4: Insertar Datos en Orders

```sql
INSERT INTO dbo.Orders VALUES
(10248,'ALFKI',5,'1996-07-04','1996-08-01','1996-07-16',3,32.38,'Alfreds Futterkiste','Obere Str. 57','Berlin',NULL,'12209','Germany'),
(10249,'ANATR',6,'1996-07-05','1996-08-16','1996-07-10',1,11.61,'Ana Trujillo Emparedados','Avda. de la Constitucion 2222','Mexico D.F.',NULL,'05021','Mexico'),
(10250,'AROUT',4,'1996-07-08','1996-08-05','1996-07-12',2,65.83,'Around the Horn','120 Hanover Sq.','London',NULL,'WA1 1DP','UK'),
(10251,'BOLID',3,'1996-07-08','1996-08-05','1996-07-15',1,41.34,'Bolido Comidas preparadas','C/ Araquil, 67','Madrid',NULL,'28023','Spain'),
(10252,'BONAP',4,'1996-07-09','1996-08-06','1996-07-11',2,51.30,'Bon app''','12, rue des Bouchers','Marseille',NULL,'13008','France'),
(10253,'AROUT',3,'1996-07-10','1996-07-24','1996-07-16',2,58.17,'Around the Horn','120 Hanover Sq.','London',NULL,'WA1 1DP','UK'),
(10254,'CHOPS',5,'1996-07-11','1996-08-08','1996-07-23',2,22.98,'Chop-suey Chinese','Hauptstr. 29','Bern',NULL,'3012','Switzerland'),
(10255,'BLAUS',9,'1996-07-12','1996-08-09','1996-07-15',3,148.33,'Blauer See Delikatessen','Forsterstr. 57','Mannheim',NULL,'68306','Germany'),
(10256,'ERNSH',3,'1996-07-15','1996-08-12','1996-07-17',2,13.97,'Ernst Handel','Kirchgasse 6','Graz',NULL,'8010','Austria'),
(10257,'BERGS',4,'1996-07-16','1996-08-13','1996-07-22',3,81.91,'Berglunds snabbkop','Berguvsvagen 8','Lulea',NULL,'S-958 22','Sweden'),
(10258,'ERNSH',1,'1996-07-17','1996-08-14','1996-07-23',1,140.51,'Ernst Handel','Kirchgasse 6','Graz',NULL,'8010','Austria'),
(10259,'CENTC',4,'1996-07-18','1996-08-15','1996-07-25',3,3.25,'Centro comercial Moctezuma','Sierras de Granada 9993','Mexico D.F.',NULL,'05022','Mexico'),
(10260,'BOTTM',4,'1996-07-19','1996-08-16','1996-07-29',1,55.09,'Bottom-Dollar Markets','23 Tsawassen Blvd.','Tsawassen','BC','T2F 8M4','Canada'),
(10261,'CACTU',4,'1996-07-19','1996-08-16','1996-07-30',2,3.05,'Cactus Comidas para llevar','Cerrito 333','Buenos Aires',NULL,'1010','Argentina'),
(10262,'DRACD',8,'1996-07-22','1996-08-19','1996-07-25',3,48.29,'Drachenblut Delikatessen','Walserweg 21','Aachen',NULL,'52066','Germany'),
(10263,'ERNSH',9,'1996-07-23','1996-08-20','1996-07-31',3,146.06,'Ernst Handel','Kirchgasse 6','Graz',NULL,'8010','Austria'),
(10264,'FOLKO',6,'1996-07-24','1996-08-21','1996-08-23',3,3.67,'Folk och fa HB','Akergatan 24','Bracke',NULL,'S-844 67','Sweden'),
(10265,'BLONP',2,'1996-07-25','1996-08-22','1996-08-12',1,55.28,'Blondesddsl pere et fils','24, place Kleber','Strasbourg',NULL,'67000','France'),
(10266,'COMMI',3,'1996-07-26','1996-09-06','1996-07-31',3,25.73,'Comercio Mineiro','Av. dos Lusiadas, 23','Sao Paulo','SP','05432-043','Brazil'),
(10267,'FRANK',4,'1996-07-29','1996-08-26','1996-08-06',1,208.58,'Frankenversand','Berliner Platz 43','Munchen',NULL,'80805','Germany'),
(10268,'GROSR',8,'1996-07-30','1996-08-27','1996-08-02',3,66.29,'GROSELLA-Restaurante','5to. Piso','Caracas','DF','1081','Venezuela'),
(10269,'GODOS',5,'1996-07-31','1996-08-14','1996-08-09',1,4.56,'Godos Cocina Tipica','C/ Romero, 33','Sevilla',NULL,'41101','Spain'),
(10270,'ERNSH',1,'1996-08-01','1996-08-29','1996-08-02',1,136.54,'Ernst Handel','Kirchgasse 6','Graz',NULL,'8010','Austria'),
(10271,'DRACD',6,'1996-08-01','1996-08-29','1996-08-30',2,4.54,'Drachenblut Delikatessen','Walserweg 21','Aachen',NULL,'52066','Germany'),
(10272,'COMMI',6,'1996-08-02','1996-08-30','1996-08-06',2,98.03,'Comercio Mineiro','Av. dos Lusiadas, 23','Sao Paulo','SP','05432-043','Brazil'),
(10273,'ALFKI',3,'1996-08-05','1996-09-02','1996-08-12',3,76.07,'Alfreds Futterkiste','Obere Str. 57','Berlin',NULL,'12209','Germany'),
(10274,'ANATR',6,'1996-08-06','1996-09-03','1996-08-16',1,6.01,'Ana Trujillo Emparedados','Avda. de la Constitucion 2222','Mexico D.F.',NULL,'05021','Mexico'),
(10275,'BERGS',1,'1996-08-07','1996-09-04','1996-08-09',1,26.93,'Berglunds snabbkop','Berguvsvagen 8','Lulea',NULL,'S-958 22','Sweden'),
(10276,'BLAUS',8,'1996-08-08','1996-08-22','1996-08-14',3,13.84,'Blauer See Delikatessen','Forsterstr. 57','Mannheim',NULL,'68306','Germany'),
(10277,'BONAP',2,'1996-08-09','1996-09-06','1996-08-13',3,125.77,'Bon app''','12, rue des Bouchers','Marseille',NULL,'13008','France'),
(10278,'BERGS',8,'1996-08-12','1996-09-09','1996-08-16',2,92.69,'Berglunds snabbkop','Berguvsvagen 8','Lulea',NULL,'S-958 22','Sweden'),
(10279,'AROUT',8,'1996-08-13','1996-09-10','1996-08-16',2,25.83,'Around the Horn','120 Hanover Sq.','London',NULL,'WA1 1DP','UK');
```

## Paso 2.5: Crear Tabla Order Details

```sql
CREATE TABLE dbo.[Order Details] (
    OrderID   INT      NOT NULL,
    ProductID INT      NOT NULL,
    UnitPrice MONEY    NOT NULL,
    Quantity  SMALLINT NOT NULL,
    Discount  REAL     NOT NULL,
    CONSTRAINT PK_OrderDetails PRIMARY KEY (OrderID, ProductID)
);
```

## Paso 2.6: Insertar Datos en Order Details

```sql
INSERT INTO dbo.[Order Details] VALUES
(10248,11,14.00,12,0),(10248,42,9.80,10,0),(10248,72,34.80,5,0),
(10249,14,18.60,9,0),(10249,51,42.40,40,0),
(10250,41,7.70,10,0),(10250,51,42.40,35,0.15),(10250,65,16.80,15,0.15),
(10251,22,16.80,6,0.05),(10251,57,15.60,15,0.05),(10251,65,16.80,20,0),
(10252,20,64.80,40,0.05),(10252,33,2.00,25,0.05),(10252,60,27.20,40,0),
(10253,31,10.00,20,0),(10253,39,14.40,42,0),(10253,49,16.00,40,0),
(10254,24,3.60,15,0.15),(10254,55,19.20,21,0.15),(10254,74,8.00,21,0),
(10255,2,15.20,20,0),(10255,16,13.90,35,0),(10255,36,15.20,25,0),(10255,59,44.00,30,0),
(10256,53,26.20,15,0),(10256,77,10.40,12,0),
(10257,27,35.10,25,0),(10257,39,14.40,6,0),(10257,77,10.40,15,0),
(10258,2,15.20,50,0.2),(10258,5,17.00,65,0.25),(10258,32,25.60,6,0),
(10259,21,8.00,10,0),(10259,37,20.80,1,0),
(10260,41,7.70,16,0.25),(10260,57,15.60,50,0),(10260,62,39.40,15,0.25),(10260,70,12.00,21,0.25),
(10261,21,8.00,20,0),(10261,35,14.40,20,0),
(10262,5,17.00,12,0.2),(10262,7,24.00,15,0),(10262,56,30.40,2,0),
(10263,16,13.90,60,0.25),(10263,24,3.60,28,0),(10263,30,20.70,40,0.25),(10263,74,8.00,36,0.25),
(10264,2,15.20,35,0),(10264,41,7.70,25,0.15),
(10265,17,31.20,30,0),(10265,70,12.00,20,0),
(10266,12,30.40,12,0.05),
(10267,40,14.70,50,0),(10267,59,44.00,70,0.15),(10267,76,14.40,15,0.15),
(10268,29,99.00,10,0),(10268,72,27.80,4,0),
(10269,33,2.00,60,0.05),(10269,72,27.80,20,0.05),
(10270,36,15.20,30,0),(10270,43,36.80,25,0),(10270,64,26.60,20,0),
(10271,33,2.00,24,0),(10271,51,42.40,48,0),
(10272,20,64.80,6,0),(10272,31,10.00,40,0),(10272,72,27.80,24,0),
(10273,10,24.80,24,0.05),(10273,31,10.00,15,0.05),(10273,33,2.00,20,0),(10273,40,14.70,60,0.05),
(10274,71,17.20,20,0),(10274,72,27.80,7,0),
(10275,24,3.60,12,0.05),(10275,59,44.00,6,0.05),
(10276,10,24.80,15,0),(10276,13,4.80,10,0),
(10277,28,36.40,20,0),(10277,62,39.40,12,0),
(10278,44,15.50,16,0),(10278,59,44.00,15,0),(10278,63,35.10,8,0),(10278,73,12.00,25,0),
(10279,17,31.20,15,0.25),(10279,36,15.20,20,0),(10279,40,14.70,12,0.25);
```

## Paso 2.7: Verificar Datos Cargados

```sql
-- Verificar conteo de registros
SELECT 'Customers' AS Tabla, COUNT(*) AS Total FROM dbo.Customers
UNION ALL
SELECT 'Orders', COUNT(*) FROM dbo.Orders
UNION ALL
SELECT 'Order Details', COUNT(*) FROM dbo.[Order Details];

-- Vista previa de cada tabla
SELECT TOP 5 * FROM dbo.Customers;
SELECT TOP 5 * FROM dbo.Orders;
SELECT TOP 5 * FROM dbo.[Order Details];
```

Resultado esperado:

| Tabla | Total |
|-------|-------|
| Customers | 30 |
| Orders | 30 |
| Order Details | 62 |

---

# FASE 3: Configurar Azure Data Factory

## Paso 3.1: Abrir Data Factory Studio

1. Ir a Azure Portal → buscar el Data Factory creado
2. Click en **Launch Studio** (o Author & Monitor)

## Paso 3.2: Crear Linked Services

### Linked Service 1: SQL Server Local (Origen On-Premise)

1. **Manage** (icono de herramientas) → **Linked services** → **+ New**
2. Buscar: **SQL Server** (NO Azure SQL Database) → **Continue**
3. Configurar:

| Campo | Valor |
|-------|-------|
| Name | `LS_SQLServer_Northwind` |
| Connect via integration runtime | `IR_OnPremise` (el que creaste en Paso 1.6) |
| Server name | `localhost` o `NOMBRE-PC\SQLEXPRESS` |
| Database name | `Northwind` |
| Authentication type | **SQL Authentication** |
| User name | `sa` (o el usuario SQL que tengas configurado) |
| Password | (tu contraseña de SQL Server) |

4. **Test connection** → debe mostrar "Connection successful"
   - Si falla: verificar que el IR este en estado "Running"
   - Si falla: verificar que SQL Server acepte conexiones remotas
   - Si falla: verificar el nombre del servidor en SSMS
5. **Create**

### Linked Service 2: Data Lake (Destino)

1. **Linked services** → **+ New**
2. Buscar: **Azure Data Lake Storage Gen2** → **Continue**
3. Configurar:

| Campo | Valor |
|-------|-------|
| Name | `LS_ADLS_DataLake` |
| Authentication | Account key |
| Account selection | From Azure subscription |
| Storage account name | `stnorthwindlakeXXXXX` |

4. **Test connection** → debe mostrar "Connection successful"
5. **Create**

## Paso 3.3: Crear Datasets

### Datasets de Origen (SQL)

**Dataset 1: DS_SQL_Customers**
1. **Author** → **Datasets** → **+ New dataset**
2. **SQL Server** (NO Azure SQL Database) → Continue
3. Configurar:
   - Name: `DS_SQL_Customers`
   - Linked service: `LS_SQLServer_Northwind`
   - Table name: `dbo.Customers`
   - Import schema: From connection/store
4. OK

**Dataset 2: DS_SQL_Orders**
1. **Datasets** → **+ New dataset** → **SQL Server** → Continue
2. Configurar:
   - Name: `DS_SQL_Orders`
   - Linked service: `LS_SQLServer_Northwind`
   - Table name: `dbo.Orders`
   - Import schema: From connection/store
3. OK

**Dataset 3: DS_SQL_OrderDetails**
1. **Datasets** → **+ New dataset** → **SQL Server** → Continue
2. Configurar:
   - Name: `DS_SQL_OrderDetails`
   - Linked service: `LS_SQLServer_Northwind`
   - Table name: `dbo.[Order Details]`
   - Import schema: From connection/store
3. OK

### Datasets de Destino RAW (CSV)

**Dataset 4: DS_CSV_Customers_Raw**
1. **Datasets** → **+ New dataset**
2. Azure Data Lake Storage Gen2 → **DelimitedText** → Continue
3. Configurar:
   - Name: `DS_CSV_Customers_Raw`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `raw` / `customers`
   - First row as header: ✓
   - Import schema: None
4. OK

**Dataset 5: DS_CSV_Orders_Raw**
1. Repetir el mismo proceso
2. Configurar:
   - Name: `DS_CSV_Orders_Raw`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `raw` / `orders`
   - First row as header: ✓
3. OK

**Dataset 6: DS_CSV_OrderDetails_Raw**
1. Repetir el mismo proceso
2. Configurar:
   - Name: `DS_CSV_OrderDetails_Raw`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `raw` / `order_details`
   - First row as header: ✓
3. OK

### Datasets de Destino CURATED (Parquet)

**Dataset 7: DS_Parquet_Customers_Curated**
1. **Datasets** → **+ New dataset**
2. Azure Data Lake Storage Gen2 → **Parquet** → Continue
3. Configurar:
   - Name: `DS_Parquet_Customers_Curated`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `curated` / `customers_clean`
   - Import schema: None
4. OK

**Dataset 8: DS_Parquet_Orders_Curated**
1. Repetir el mismo proceso
2. Configurar:
   - Name: `DS_Parquet_Orders_Curated`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `curated` / `orders_clean`
3. OK

**Dataset 9: DS_Parquet_OrderDetails_Curated**
1. Repetir el mismo proceso
2. Configurar:
   - Name: `DS_Parquet_OrderDetails_Curated`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `curated` / `order_details_clean`
3. OK

**Dataset 10: DS_Parquet_Analytics**
1. Repetir el mismo proceso
2. Configurar:
   - Name: `DS_Parquet_Analytics`
   - Linked service: `LS_ADLS_DataLake`
   - File path: `curated` / `analytics`
3. OK

4. **Publish all** (guardar todos los cambios)

---

# FASE 3.5: Carga Inicial a RAW (Antes de crear Data Flows)

> **IMPORTANTE:** Los Data Flows necesitan datos en RAW para detectar columnas y permitir vista previa.
> Antes de continuar con la Fase 4, se debe ejecutar la copia de datos a RAW usando el pipeline definitivo.
> Todo se hace en **un solo pipeline**. Primero se crean las Copy Activities, se ejecutan para llenar RAW,
> y luego se agregan los Data Flows al mismo pipeline.

## Paso 3.5.1: Crear el Pipeline Definitivo (solo Copy Activities por ahora)

1. **Author** → **Pipelines** → **+ New pipeline**
2. Name: `PL_Migrar_Northwind_Lake`

### Copy Activity 1: Customers
1. **Activities** → **Move & transform** → arrastrar **Copy data**
2. Configurar:
   - **General:** Name: `Copy_Customers_RAW`
   - **Source:** Source dataset: `DS_SQL_Customers`
   - **Sink:** Sink dataset: `DS_CSV_Customers_Raw`
     - Extension del archivo: `.csv`

### Copy Activity 2: Orders
1. Arrastrar otro **Copy data**
2. Configurar:
   - **General:** Name: `Copy_Orders_RAW`
   - **Source:** Source dataset: `DS_SQL_Orders`
   - **Sink:** Sink dataset: `DS_CSV_Orders_Raw`
     - Extension del archivo: `.csv`

### Copy Activity 3: Order Details
1. Arrastrar otro **Copy data**
2. Configurar:
   - **General:** Name: `Copy_OrderDetails_RAW`
   - **Source:** Source dataset: `DS_SQL_OrderDetails`
   - **Sink:** Sink dataset: `DS_CSV_OrderDetails_Raw`
     - Extension del archivo: `.csv`

> **NOTA:** Las 3 Copy Activities NO se conectan entre si. Se ejecutan en paralelo.

3. **Publish all**
4. Click **Debug** → ejecutar SOLO las Copy Activities

## Paso 3.5.2: Verificar Datos en RAW

Esperar a que las 3 actividades muestren ✓ (check verde) en Monitor.

Verificar en PowerShell:

```powershell
az storage fs file list `
  --file-system raw `
  --path customers `
  --account-name <NORTHWIND_STORAGE_ACCOUNT> `
  --account-key $storageKey `
  --output table

az storage fs file list `
  --file-system raw `
  --path orders `
  --account-name <NORTHWIND_STORAGE_ACCOUNT> `
  --account-key $storageKey `
  --output table

az storage fs file list `
  --file-system raw `
  --path order_details `
  --account-name <NORTHWIND_STORAGE_ACCOUNT> `
  --account-key $storageKey `
  --output table
```

Resultado esperado: 3 archivos CSV, uno en cada directorio.

> Una vez confirmado que RAW tiene datos, continuar con la Fase 4 para crear los Data Flows.
> Despues de crear los Data Flows, se agregaran al **mismo pipeline** `PL_Migrar_Northwind_Lake` en la Fase 5.

---

# FASE 4: Crear Data Flows (Transformaciones)

## Paso 4.1: Data Flow - Customers

1. **Author** → **Data flows** → **+ New data flow**
2. Name: `DF_Transform_Customers`

### Transformacion 1: Source (Leer desde RAW)
1. Click **Add Source**
2. Configurar:
   - Output stream name: `SourceCustomers`
   - Source type: Dataset
   - Dataset: `DS_CSV_Customers_Raw`
   - Allow schema drift: ✓

### Transformacion 2: Filter (Eliminar nulos)
1. Click **+** en SourceCustomers → **Filter**
2. Configurar:
   - Output stream name: `FilterValidCustomers`
   - Filter on:
```
!isNull(CompanyName) && !isNull(CustomerID)
```

### Transformacion 3: Derived Column (Columnas calculadas)
1. Click **+** en FilterValidCustomers → **Derived Column**
2. Configurar:
   - Output stream name: `AddMetadataCustomers`

| Column | Expression |
|--------|-----------|
| Country | upper(Country) |
| Region | iif(isNull(Region), 'N/A', Region) |
| nombre_contacto_upper | upper(ContactName) |
| ubicacion_completa | concat(City, ', ', Country) |
| fecha_carga | currentTimestamp() |

### Transformacion 4: Sink (Guardar en Parquet)
1. Click **+** en AddMetadataCustomers → **Sink**
2. Configurar:
   - Output stream name: `SinkCustomersCurated`
   - Sink type: Dataset
   - Dataset: `DS_Parquet_Customers_Curated`
   - Settings:
     - Clear folder: ✓
     - File name option: Output to single file
     - Output to single file: `customers_clean.parquet`

Flujo visual final:
```
SourceCustomers → FilterValidCustomers → AddMetadataCustomers → SinkCustomersCurated
```

## Paso 4.2: Data Flow - Orders

1. **Data flows** → **+ New data flow**
2. Name: `DF_Transform_Orders`

### Transformacion 1: Source
1. Click **Add Source**
2. Configurar:
   - Output stream name: `SourceOrders`
   - Dataset: `DS_CSV_Orders_Raw`
   - Allow schema drift: ✓

### Transformacion 2: Filter
1. Click **+** → **Filter**
2. Configurar:
   - Output stream name: `FilterValidOrders`
   - Filter on:
```
!isNull(OrderID) && !isNull(OrderDate)
```

### Transformacion 3: Derived Column
1. Click **+** → **Derived Column**
2. Configurar:
   - Output stream name: `AddMetadataOrders`

| Column | Expression |
|--------|-----------|
| anio_orden | year(toTimestamp(OrderDate)) |
| mes_orden | month(toTimestamp(OrderDate)) |
| dias_envio | iif(isNull(ShippedDate), toInteger(0), toInteger(divide(toLong(toTimestamp(ShippedDate)) - toLong(toTimestamp(OrderDate)), 86400000))) |
| tiene_retraso | iif(isNull(ShippedDate), false(), toTimestamp(ShippedDate) > toTimestamp(RequiredDate)) |
| fecha_carga | currentTimestamp() |

> **NOTA:** Si `dias_envio` da error de tipos, simplifica a:
> ```
> iif(isNull(ShippedDate), 0, toInteger(divide(toLong(toTimestamp(ShippedDate)) - toLong(toTimestamp(OrderDate)), 86400000)))
> ```
> O si sigue dando problemas, usa solo:
> ```
> toInteger(0)
> ```
> como placeholder y continua con el resto.

### Transformacion 4: Sink
1. Click **+** → **Sink**
2. Configurar:
   - Output stream name: `SinkOrdersCurated`
   - Dataset: `DS_Parquet_Orders_Curated`
   - Settings:
     - Clear folder: ✓
     - File name option: Output to single file
     - Output to single file: `orders_clean.parquet`

Flujo visual final:
```
SourceOrders → FilterValidOrders → AddMetadataOrders → SinkOrdersCurated
```

## Paso 4.3: Data Flow - Order Details

1. **Data flows** → **+ New data flow**
2. Name: `DF_Transform_OrderDetails`

### Transformacion 1: Source
1. Click **Add Source**
2. Configurar:
   - Output stream name: `SourceOrderDetails`
   - Dataset: `DS_CSV_OrderDetails_Raw`
   - Allow schema drift: ✓

### Transformacion 2: Derived Column (Calculos)
1. Click **+** → **Derived Column**
2. Configurar:
   - Output stream name: `AddCalculations`

| Column | Expression |
|--------|-----------|
| subtotal | toDecimal(UnitPrice) * toDecimal(Quantity) |
| descuento_aplicado | toDecimal(UnitPrice) * toDecimal(Quantity) * toDecimal(Discount) |
| total_linea | (toDecimal(UnitPrice) * toDecimal(Quantity)) - (toDecimal(UnitPrice) * toDecimal(Quantity) * toDecimal(Discount)) |
| fecha_carga | currentTimestamp() |

### Transformacion 3: Sink 1 (Detalle limpio)
1. Click **+** en AddCalculations → **Sink**
2. Configurar:
   - Output stream name: `SinkDetailsCurated`
   - Dataset: `DS_Parquet_OrderDetails_Curated`
   - Settings:
     - Clear folder: ✓
     - File name option: Output to single file
     - Output to single file: `order_details_clean.parquet`

### Transformacion 4: Aggregate (Para analytics)
1. Click **+** en **AddCalculations** (no en el Sink, sino en AddCalculations) → **Aggregate**
2. Configurar:
   - Output stream name: `AggregateByOrder`
   - Group by: `OrderID`
   - Aggregates:

| Column | Expression |
|--------|-----------|
| total_orden | sum(total_linea) |
| cantidad_productos | count(ProductID) |
| descuento_total | sum(descuento_aplicado) |

### Transformacion 5: Sink 2 (Analytics)
1. Click **+** en AggregateByOrder → **Sink**
2. Configurar:
   - Output stream name: `SinkAnalytics`
   - Dataset: `DS_Parquet_Analytics`
   - Settings:
     - Clear folder: ✓
     - File name option: Output to single file
     - Output to single file: `resumen_ordenes.parquet`

Flujo visual final (dos salidas):
```
                                    ├→ SinkDetailsCurated
SourceOrderDetails → AddCalculations
                                    ├→ AggregateByOrder → SinkAnalytics
```

3. **Publish all**

---

# FASE 5: Agregar Data Flows al Pipeline

> **NOTA:** El pipeline `PL_Migrar_Northwind_Lake` ya fue creado en la Fase 3.5 con las 3 Copy Activities.
> Las Copy Activities ya se ejecutaron y RAW tiene datos.
> Ahora se agregan los Data Flows al **mismo pipeline** para completar la migracion a CURATED.

## Paso 5.1: Agregar Data Flow Activities (Transformacion a CURATED)

### Data Flow Activity 1: Transform Customers

1. En el pipeline `PL_Migrar_Northwind_Lake`, arrastrar **Data flow** desde **Move & transform**
2. Conectar flecha desde `Copy_Customers_RAW` → esta actividad (On Success, flecha verde)
3. Configurar:
   - **General:**
     - Name: `Execute_DF_Customers`
   - **Settings:**
     - Data flow: `DF_Transform_Customers`
     - Staging linked service: `LS_ADLS_DataLake`
     - Staging storage folder: `raw` / `staging`
     - Compute type: General purpose
     - Core count: 4 (+ 4 Driver cores)

### Data Flow Activity 2: Transform Orders

1. Arrastrar otro **Data flow**
2. Conectar flecha desde `Copy_Orders_RAW` → esta actividad
3. Configurar:
   - **General:**
     - Name: `Execute_DF_Orders`
   - **Settings:**
     - Data flow: `DF_Transform_Orders`
     - Staging: `LS_ADLS_DataLake`, folder: `raw` / `staging`
     - Compute: General purpose, 4 cores

### Data Flow Activity 3: Transform Order Details

1. Arrastrar otro **Data flow**
2. Conectar flecha desde `Copy_OrderDetails_RAW` → esta actividad
3. Configurar:
   - **General:**
     - Name: `Execute_DF_OrderDetails`
   - **Settings:**
     - Data flow: `DF_Transform_OrderDetails`
     - Staging: `LS_ADLS_DataLake`, folder: `raw` / `staging`
     - Compute: General purpose, 4 cores

## Paso 5.2: Estructura Final del Pipeline

El pipeline `PL_Migrar_Northwind_Lake` debe verse asi (6 actividades, 1 solo pipeline):

```
Copy_Customers_RAW     ──(success)──→  Execute_DF_Customers
Copy_Orders_RAW        ──(success)──→  Execute_DF_Orders
Copy_OrderDetails_RAW  ──(success)──→  Execute_DF_OrderDetails
```

- Las 3 Copy Activities se ejecutan en **paralelo** (sin dependencia entre ellas)
- Cada Copy Activity conecta con su Data Flow correspondiente (flecha verde, On Success)
- Los Data Flows se ejecutan al completar su Copy Activity

3. **Publish all**

---

# FASE 6: Ejecutar y Validar

## Paso 6.1: Ejecutar el Pipeline

1. En el pipeline `PL_Migrar_Northwind_Lake`
2. Click **Debug** (para prueba) o **Add trigger** → **Trigger now** (para produccion)
3. Click **OK** para confirmar

## Paso 6.2: Monitorear la Ejecucion

1. **Monitor** (icono de grafico) → **Pipeline runs**
2. Esperar a que termine (puede tomar 5-10 minutos por los Data Flows)
3. Verificar que todas las actividades muestren ✓ (check verde)
4. Si alguna falla: click en la actividad fallida → ver **Error details**

## Paso 6.3: Validar Archivos en RAW

```powershell
# Ver archivos en RAW/customers
az storage fs file list `
  --file-system raw `
  --path customers `
  --account-name $storageName `
  --account-key $storageKey `
  --output table

# Ver archivos en RAW/orders
az storage fs file list `
  --file-system raw `
  --path orders `
  --account-name $storageName `
  --account-key $storageKey `
  --output table

# Ver archivos en RAW/order_details
az storage fs file list `
  --file-system raw `
  --path order_details `
  --account-name $storageName `
  --account-key $storageKey `
  --output table
```

Resultado esperado: 3 archivos CSV, uno en cada directorio.

## Paso 6.4: Validar Archivos en CURATED

```powershell
# Ver archivos en CURATED/customers_clean
az storage fs file list `
  --file-system curated `
  --path customers_clean `
  --account-name $storageName `
  --account-key $storageKey `
  --output table

# Ver archivos en CURATED/orders_clean
az storage fs file list `
  --file-system curated `
  --path orders_clean `
  --account-name $storageName `
  --account-key $storageKey `
  --output table

# Ver archivos en CURATED/order_details_clean
az storage fs file list `
  --file-system curated `
  --path order_details_clean `
  --account-name $storageName `
  --account-key $storageKey `
  --output table

# Ver archivos en CURATED/analytics
az storage fs file list `
  --file-system curated `
  --path analytics `
  --account-name $storageName `
  --account-key $storageKey `
  --output table
```

Resultado esperado: 4 archivos Parquet (customers_clean, orders_clean, order_details_clean, resumen_ordenes).

## Paso 6.5: Validacion en el Portal

1. Azure Portal → Storage Account → **Containers**
2. Navegar por `raw/` → verificar CSV
3. Navegar por `curated/` → verificar Parquet
4. Los archivos Parquet no se pueden leer directamente, pero puedes verificar su tamaño

---

# FASE 7: Exportar Codigo Fuente

## Paso 7.1: Exportar Pipeline como ARM Template

1. En Data Factory Studio → **Manage** → **ARM template** → **Export ARM template**
2. Descargar el archivo ZIP
3. Contiene los JSON de todo: Linked Services, Datasets, Data Flows, Pipelines

## Paso 7.2: Exportar JSON Individual (Alternativa)

En Data Factory Studio:
1. Click en cada recurso (Pipeline, Data Flow, etc.)
2. En la esquina superior derecha, click en **{}** (Code/JSON)
3. Copiar el JSON

---

# Resumen de Entregables

| Entregable | Archivo/Recurso |
|------------|-----------------|
| **Arquitectura de datos** | ARQUITECTURA_DATOS.html (diagrama visual) |
| **Scripts de creacion de tablas** | SQL de CREATE TABLE + INSERT (Pasos 2.1 a 2.6) |
| **Construccion de pipeline** | Pipeline en ADF con 3 Copy + 3 Data Flows |
| **Codigo fuente** | ARM Template exportado + Scripts PowerShell (Fase 1) |

---

# Limpieza de Recursos (al finalizar)

```powershell
# Eliminar todo el resource group (Storage Account + Data Factory)
az group delete --name $resourceGroup --yes --no-wait

Write-Host "Recursos de Azure eliminandose en segundo plano..."
```

> **IMPORTANTE:** No ejecutar la limpieza hasta haber presentado la practica y exportado los entregables.

> **NOTA:** El Self-Hosted IR en tu PC se puede desinstalar desde Panel de Control → Programas si ya no lo necesitas. Tu SQL Server local y la base Northwind NO se eliminan con este comando, siguen en tu PC.

---

# Solucion de Problemas Comunes

| Error | Causa | Solucion |
|-------|-------|----------|
| Connection failed (SQL) | IR no esta corriendo | Verificar que el Self-Hosted IR este en estado "Running" |
| IR Offline | PC apagada o sin internet | Encender PC y verificar que el servicio IR este activo |
| Test connection failed | Nombre del servidor incorrecto | Usar el mismo nombre que funciona en SSMS |
| BadRequest en Data Flow | Expresion invalida | Verificar tipos de datos, usar Data Flow Debug |
| File not found (ADLS) | Directorio no existe | Crear directorios con az storage fs directory create |
| Cross Join error | ADF no soporta cross join libre | Usar columna dummy join_key = 1 con Inner Join |
| Function 'days' error | Tipo incorrecto | Usar dayOfMonth() o calcular con toLong() |
| Staging folder error | Carpeta staging no existe | Crear directorio staging en raw |
| SQL Server no acepta conexiones | TCP/IP deshabilitado | Abrir SQL Server Configuration Manager → Protocols → Habilitar TCP/IP |
