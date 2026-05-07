# Arquitectura de Datos - Práctica Calificada N°1
## Migración Northwind SQL Server → Azure Data Lake (RAW + CURATED)

**Autor:** Edgardo Solís Cornelio
**Fecha:** Marzo 2026

---

## 1. Diagrama de Arquitectura General

```
┌──────────────────────┐
│   ORIGEN (On-Premise)│
│                      │
│   SQL Server         │
│   Base de datos:     │
│   Northwind          │
│                      │
│   ┌──────────────┐   │
│   │  Customers   │   │
│   │  Orders      │   │
│   │  Order_Details│  │
│   └──────────────┘   │
└──────────┬───────────┘
           │
           │ Conexión vía
           │ Integration Runtime
           ▼
┌──────────────────────────────────────────────────────┐
│              AZURE DATA FACTORY                       │
│                                                       │
│  ┌─────────────────────────────────────────────┐     │
│  │         PL_Migrar_Northwind_Lake             │     │
│  │                                              │     │
│  │  ┌──────────┐   ┌──────────┐   ┌──────────┐│     │
│  │  │ Copy     │   │ Copy     │   │ Copy     ││     │
│  │  │Customers │   │ Orders   │   │ Order    ││     │
│  │  │ → RAW    │   │ → RAW    │   │ Details  ││     │
│  │  │          │   │          │   │ → RAW    ││     │
│  │  └────┬─────┘   └────┬─────┘   └────┬─────┘│     │
│  │       │              │              │       │     │
│  │       ▼              ▼              ▼       │     │
│  │  ┌──────────────────────────────────────┐   │     │
│  │  │         DATA FLOWS                    │   │     │
│  │  │                                       │   │     │
│  │  │  DF_Transform_Customers               │   │     │
│  │  │  DF_Transform_Orders                  │   │     │
│  │  │  DF_Transform_OrderDetails            │   │     │
│  │  │                                       │   │     │
│  │  │  Transformaciones:                    │   │     │
│  │  │  - Limpieza de nulos                  │   │     │
│  │  │  - Conversión de tipos                │   │     │
│  │  │  - Columnas calculadas                │   │     │
│  │  │  - Filtrado de registros válidos      │   │     │
│  │  │  - Agregaciones                       │   │     │
│  │  └──────────────────────────────────────┘   │     │
│  └─────────────────────────────────────────────┘     │
└──────────────────────┬───────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────┐
│        AZURE DATA LAKE STORAGE GEN2                   │
│        (Arquitectura Medallion)                       │
│                                                       │
│  ┌─────────────────────┐  ┌────────────────────────┐ │
│  │     CAPA RAW         │  │    CAPA CURATED        │ │
│  │   (Datos Crudos)     │  │  (Datos Procesados)    │ │
│  │                      │  │                        │ │
│  │  /raw/               │  │  /curated/             │ │
│  │   ├── customers/     │  │   ├── customers_clean/ │ │
│  │   │   └── *.csv      │  │   │   └── *.parquet    │ │
│  │   ├── orders/        │  │   ├── orders_clean/    │ │
│  │   │   └── *.csv      │  │   │   └── *.parquet    │ │
│  │   └── order_details/ │  │   ├── order_details/   │ │
│  │       └── *.csv      │  │   │   └── *.parquet    │ │
│  │                      │  │   └── analytics/       │ │
│  │  Formato: CSV        │  │       └── *.parquet    │ │
│  │  Sin transformar     │  │                        │ │
│  │  Copia exacta        │  │  Formato: Parquet      │ │
│  │                      │  │  Limpio y enriquecido  │ │
│  └─────────────────────┘  └────────────────────────┘ │
└──────────────────────────────────────────────────────┘
```

---

## 2. Componentes de la Arquitectura

### 2.1 Origen de Datos

| Componente | Detalle |
|------------|---------|
| **Motor** | SQL Server (simula on-premise) |
| **Base de datos** | Northwind |
| **Tablas seleccionadas** | Customers, Orders, Order_Details |
| **Conexión** | Azure SQL Database (simula on-premise) |

### 2.2 Orquestación (Azure Data Factory)

| Componente | Nombre | Descripción |
|------------|--------|-------------|
| **Linked Service** | LS_SQLServer_Northwind | Conexión al SQL Server origen |
| **Linked Service** | LS_ADLS_DataLake | Conexión al Data Lake destino |
| **Pipeline** | PL_Migrar_Northwind_Lake | Pipeline principal de migración |
| **Data Flow** | DF_Transform_Customers | Transformación de clientes |
| **Data Flow** | DF_Transform_Orders | Transformación de órdenes |
| **Data Flow** | DF_Transform_OrderDetails | Transformación de detalles |

### 2.3 Destino (Azure Data Lake Storage Gen2)

| Capa | Contenedor | Formato | Propósito |
|------|-----------|---------|-----------|
| **RAW** | `/raw/` | CSV | Copia exacta de las tablas origen |
| **CURATED** | `/curated/` | Parquet | Datos limpios, transformados y enriquecidos |

---

## 3. Tablas Seleccionadas de Northwind

### 3.1 Customers (Clientes)

| Columna | Tipo SQL | Descripción |
|---------|----------|-------------|
| CustomerID | NCHAR(5) | ID del cliente (PK) |
| CompanyName | NVARCHAR(40) | Nombre de la empresa |
| ContactName | NVARCHAR(30) | Persona de contacto |
| ContactTitle | NVARCHAR(30) | Cargo del contacto |
| Address | NVARCHAR(60) | Dirección |
| City | NVARCHAR(15) | Ciudad |
| Region | NVARCHAR(15) | Región |
| PostalCode | NVARCHAR(10) | Código postal |
| Country | NVARCHAR(15) | País |
| Phone | NVARCHAR(24) | Teléfono |
| Fax | NVARCHAR(24) | Fax |

### 3.2 Orders (Órdenes)

| Columna | Tipo SQL | Descripción |
|---------|----------|-------------|
| OrderID | INT | ID de la orden (PK) |
| CustomerID | NCHAR(5) | ID del cliente (FK) |
| EmployeeID | INT | ID del empleado (FK) |
| OrderDate | DATETIME | Fecha de la orden |
| RequiredDate | DATETIME | Fecha requerida |
| ShippedDate | DATETIME | Fecha de envío |
| ShipVia | INT | ID del transportista |
| Freight | MONEY | Costo de envío |
| ShipName | NVARCHAR(40) | Nombre de envío |
| ShipAddress | NVARCHAR(60) | Dirección de envío |
| ShipCity | NVARCHAR(15) | Ciudad de envío |
| ShipRegion | NVARCHAR(15) | Región de envío |
| ShipPostalCode | NVARCHAR(10) | Código postal envío |
| ShipCountry | NVARCHAR(15) | País de envío |

### 3.3 Order_Details (Detalle de Órdenes)

| Columna | Tipo SQL | Descripción |
|---------|----------|-------------|
| OrderID | INT | ID de la orden (FK) |
| ProductID | INT | ID del producto (FK) |
| UnitPrice | MONEY | Precio unitario |
| Quantity | SMALLINT | Cantidad |
| Discount | REAL | Descuento |

---

## 4. Flujo de Datos Detallado

### 4.1 Fase 1: Copia a RAW (Sin transformación)

```
SQL Server → Copy Activity → ADLS Gen2 (RAW)
                                │
                                ├── /raw/customers/customers.csv
                                ├── /raw/orders/orders.csv
                                └── /raw/order_details/order_details.csv
```

**Características:**
- Copia exacta de los datos origen
- Formato CSV con encabezados
- Sin ninguna transformación
- Preserva datos originales como respaldo

### 4.2 Fase 2: Transformación a CURATED (Data Flows)

#### Customers → customers_clean
```
Transformaciones aplicadas:
1. Eliminar registros con CompanyName nulo
2. Estandarizar Country a mayúsculas
3. Reemplazar Region NULL por 'N/A'
4. Agregar columna: nombre_contacto_upper = UPPER(ContactName)
5. Agregar columna: ubicacion_completa = CONCAT(City, ', ', Country)
6. Agregar columna: fecha_carga = currentTimestamp()
```

#### Orders → orders_clean
```
Transformaciones aplicadas:
1. Filtrar órdenes con OrderDate no nulo
2. Columna calculada: anio_orden = YEAR(OrderDate)
3. Columna calculada: mes_orden = MONTH(OrderDate)
4. Columna calculada: dias_envio = ShippedDate - OrderDate (en días)
5. Columna calculada: tiene_retraso = ShippedDate > RequiredDate
6. Agregar columna: fecha_carga = currentTimestamp()
```

#### Order_Details → order_details_clean + analytics
```
Transformaciones aplicadas:
1. Columna calculada: subtotal = UnitPrice * Quantity
2. Columna calculada: descuento_aplicado = subtotal * Discount
3. Columna calculada: total_linea = subtotal - descuento_aplicado
4. Agregar columna: fecha_carga = currentTimestamp()

Agregación (analytics):
- Agrupar por OrderID
- total_orden = SUM(total_linea)
- cantidad_productos = COUNT(ProductID)
- descuento_total = SUM(descuento_aplicado)
```

---

## 5. Estructura del Pipeline

```
PL_Migrar_Northwind_Lake
│
├── [PARALELO] Fase 1: Copia a RAW
│   ├── Copy_Customers_RAW
│   ├── Copy_Orders_RAW
│   └── Copy_OrderDetails_RAW
│
└── [SECUENCIAL - después de Fase 1] Fase 2: Transformación a CURATED
    ├── Execute_DF_Transform_Customers
    ├── Execute_DF_Transform_Orders
    └── Execute_DF_Transform_OrderDetails
```

---

## 6. Linked Services

| Nombre | Tipo | Conexión |
|--------|------|----------|
| LS_SQLServer_Northwind | Azure SQL Database | SQL Server con Northwind |
| LS_ADLS_DataLake | Azure Data Lake Storage Gen2 | Storage Account del Data Lake |

---

## 7. Datasets

| Nombre | Tipo | Linked Service | Ubicación |
|--------|------|----------------|-----------|
| DS_SQL_Customers | Azure SQL | LS_SQLServer_Northwind | dbo.Customers |
| DS_SQL_Orders | Azure SQL | LS_SQLServer_Northwind | dbo.Orders |
| DS_SQL_OrderDetails | Azure SQL | LS_SQLServer_Northwind | dbo.[Order Details] |
| DS_CSV_Customers_Raw | DelimitedText | LS_ADLS_DataLake | raw/customers/ |
| DS_CSV_Orders_Raw | DelimitedText | LS_ADLS_DataLake | raw/orders/ |
| DS_CSV_OrderDetails_Raw | DelimitedText | LS_ADLS_DataLake | raw/order_details/ |
| DS_Parquet_Customers_Curated | Parquet | LS_ADLS_DataLake | curated/customers_clean/ |
| DS_Parquet_Orders_Curated | Parquet | LS_ADLS_DataLake | curated/orders_clean/ |
| DS_Parquet_OrderDetails_Curated | Parquet | LS_ADLS_DataLake | curated/order_details_clean/ |
| DS_Parquet_Analytics | Parquet | LS_ADLS_DataLake | curated/analytics/ |

---

## 8. Recursos Azure Necesarios

| Recurso | SKU/Tier | Propósito |
|---------|----------|-----------|
| Resource Group | - | Contenedor de recursos |
| Storage Account (ADLS Gen2) | Standard_LRS | Data Lake con capas |
| Azure Data Factory | V2 | Orquestación ETL |
| Azure SQL Database | S0 (Basic) | Simular SQL Server origen con Northwind |

---

## 9. Nomenclatura

| Tipo | Prefijo | Ejemplo |
|------|---------|---------|
| Resource Group | rg- | rg-northwind-lake |
| Storage Account | st | stnorthwindlake##### |
| Data Factory | adf- | adf-northwind-##### |
| SQL Server | sql- | sql-northwind-##### |
| Linked Service | LS_ | LS_SQLServer_Northwind |
| Dataset | DS_ | DS_SQL_Customers |
| Pipeline | PL_ | PL_Migrar_Northwind_Lake |
| Data Flow | DF_ | DF_Transform_Customers |
