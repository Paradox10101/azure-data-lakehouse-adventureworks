# Contexto del Proyecto Final - AdventureWorks en Azure

> Documento de referencia rapida. Si alguien del equipo abre el proyecto por primera vez, leer esto.

---

## 1. Que estamos construyendo

Un **Data Lakehouse** en Azure que toma datos de AdventureWorks (base de datos de ejemplo de Microsoft), los transforma en un modelo dimensional y los expone a PowerBI para analisis de ventas.

**Caso de uso:** Analisis comercial de ventas, productos y clientes para area comercial.

**Fuente:** AdventureWorks (OLTP). Se eligio esta BD porque es publica, tiene volumen suficiente y un modelo relacional real para demostrar transformaciones.

---

## 2. Arquitectura

```
Azure SQL DB          ADF               ADLS Gen2                  Databricks              PowerBI
(AdventureWorks) → (Copy Activity) → raw/ (Parquet)           → Notebooks PySpark      → Dashboard
                                     staging/ (Delta)  ←──── escribe tablas Silver
                                     analytics/ (Delta) ←──── escribe tablas Gold
                                                                  SQL Warehouse ──────────→
```

**Flujo de datos:**
1. ADF copia 5 tablas de AdventureWorks a `raw/` como Parquet
2. Databricks lee de `raw/`, limpia y une, y escribe en `staging/` como Delta
3. Databricks lee de `staging/` y construye el modelo dimensional en `analytics/`
4. PowerBI se conecta al SQL Warehouse de Databricks y consulta las tablas de `analytics/`

---

## 3. Infraestructura

**Resource Group:** `<RESOURCE_GROUP>` (Azure subscription 1, region Central US)

| Recurso | Nombre | Rol |
|---|---|---|
| Cuenta Almacenamiento (ADLS Gen2) | `<ADLS_STORAGE_ACCOUNT>` | Data Lake |
| Azure Data Factory | `<ADF_FACTORY_NAME>` | Ingesta SQL → Parquet |
| Azure Databricks | `<DATABRICKS_WORKSPACE>` | Transformacion + modelo |
| Access Connector | `pr-final2026` | Permite a Databricks leer ADLS |

**Container del Data Lake:** `adventureworks-datalake`

---

## 4. Capas del Data Lake (Medallion / Data Vault)

| Carpeta | Sinonimo | Formato | Que tiene |
|---|---|---|---|
| `raw/` | Bronze / RDV | Parquet | Copia exacta de AdventureWorks (sin cambios) |
| `staging/` | Silver / UDV | Delta | Datos limpios, unidos, tipos correctos |
| `analytics/` | Gold / DDV | Delta | Modelo dimensional (fact + dims) para PowerBI |

**RDV (Raw Data Vault):** datos crudos tal cual vienen del origen.
**UDV (Unified Data Vault):** datos estandarizados y consolidados.
**DDV (Derived Data Vault):** datos listos para consumo analitico.

---

## 5. Tablas de origen (AdventureWorks)

| Tabla origen | Carpeta en raw/ | Uso |
|---|---|---|
| Sales.SalesOrderHeader | `raw/sales/sales_order_header/` | Info general de orden |
| Sales.SalesOrderDetail | `raw/sales/sales_order_detail/` | Detalle linea por producto |
| Sales.Customer | `raw/sales/customer/` | Cliente (solo IDs) |
| Person.Person | `raw/person/person/` | Nombres de personas |
| Production.Product | `raw/production/product/` | Catalogo de productos |

---

## 6. Modelo de datos

### Capa Staging (UDV / staging_AdventureWorks)

| Tabla | Origen | Transformacion clave |
|---|---|---|
| `stg_sales_order` | Header + Detail | INNER JOIN por SalesOrderID |
| `stg_product` | Product | Limpieza de nulos (Color, Size, Weight) |
| `stg_customer` | Customer + Person | LEFT JOIN, `full_name` concatenado, flag `is_store` |

### Capa Analytics (DDV / analytics_AdventureWorks)

Modelo estrella:

```
            dim_date
               |
               |
  dim_product ← fact_sales → dim_customer
```

| Tabla | Descripcion | Llave |
|---|---|---|
| `fact_sales` | Una fila por linea de venta | PK: (sales_order_id, sales_order_detail_id) |
| `dim_product` | Catalogo de productos | PK: product_key |
| `dim_customer` | Catalogo de clientes | PK: customer_key |
| `dim_date` | Dimension temporal generada | PK: date_key (YYYYMMDD) |

**Relaciones en PowerBI:**
- `fact_sales.date_key` → `dim_date.date_key`
- `fact_sales.product_key` → `dim_product.product_key`
- `fact_sales.customer_key` → `dim_customer.customer_key`

---

## 7. Unity Catalog en Databricks

**Catalogo:** `<DATABRICKS_CATALOG>`

**Schemas:**
- `staging_AdventureWorks` (3 tablas)
- `analytics_AdventureWorks` (4 tablas)

---

## 8. Notebooks

Ubicacion: `05_Databricks_Notebooks/`

| # | Notebook | Hace |
|---|---|---|
| 0 | `createTablas` | DDL: crea schemas y estructura de todas las tablas |
| 1 | `carga_stg_sales_order` | JOIN header + detail → stg_sales_order |
| 2 | `carga_stg_product` | Limpieza de Product → stg_product |
| 3 | `carga_stg_customer` | JOIN customer + person → stg_customer |
| 4 | `carga_dim_date` | Genera dimension temporal |
| 5 | `carga_analytics` | Construye fact_sales + dim_product + dim_customer |

**Orden de ejecucion:** 0 → 1 → 2 → 3 → 4 → 5

---

## 9. Decisiones tecnicas

| Decision | Justificacion |
|---|---|
| **Parquet en raw/** | Formato columnar eficiente, conserva schema |
| **Delta en staging/ y analytics/** | ACID transactions, time travel, merge schema |
| **DECIMAL en montos** | Evita errores de redondeo inherentes a DOUBLE |
| **LEFT JOIN en customer** | Preserva clientes tipo tienda (sin PersonID) |
| **INNER JOIN en sales_order** | Solo interesan ordenes con detalle |
| **LOCATION explicito** | Control sobre ubicacion fisica de los datos |
| **`_id` en staging vs `_key` en analytics** | Convencion Kimball para modelo dimensional |

---

## 10. Proximos pasos

- [ ] Crear SQL Warehouse en Databricks
- [ ] Conectar PowerBI al SQL Warehouse (Partner Connect o ODBC)
- [ ] Disenar dashboard con 3 paginas (Ventas, Productos, Clientes)
- [ ] Documentar lecciones aprendidas
- [ ] Ensayar presentacion

---

## 11. Archivos clave

| Archivo | Donde |
|---|---|
| Arquitectura visual | `ARQUITECTURA_DRAWIO.drawio` / `.html` |
| Plan del proyecto | `01_Documentacion/PLAN_PROYECTO.md` |
| Division de trabajo | `01_Documentacion/DIVISION_TRABAJO.md` |
| Guia paso a paso | `01_Documentacion/GUIA_PASO_A_PASO.md` |
| Este documento | `01_Documentacion/CONTEXTO.md` |
| Notebooks | `05_Databricks_Notebooks/*.ipynb` |

---

## 12. Glosario rapido

| Termino | Significado |
|---|---|
| ADLS Gen2 | Azure Data Lake Storage Gen2 (cuenta almacenamiento con jerarquia) |
| ADF | Azure Data Factory (herramienta de ingesta) |
| Delta | Formato de tabla con ACID sobre Parquet |
| Unity Catalog | Gobernanza de datos en Databricks (catalogo, schemas, permisos) |
| SQL Warehouse | Endpoint SQL de Databricks para BI tools |
| Medallion | Arquitectura por capas (Bronze/Silver/Gold) |
| RDV/UDV/DDV | Raw/Unified/Derived Data Vault (equivalente a medallion) |
| Fact table | Tabla de hechos (metricas + llaves foraneas) |
| Dim table | Tabla de dimension (atributos descriptivos) |
| Star schema | Modelo estrella (fact + dims) |
