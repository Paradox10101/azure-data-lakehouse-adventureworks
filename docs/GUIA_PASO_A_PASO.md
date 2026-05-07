# Pasos de Ejecucion del Proyecto

Documento que describe como se desplego e implemento la solucion.

---

## Orden general del trabajo

1. Crear los recursos en Azure (Resource Group y servicios)
2. Cargar AdventureWorks en una instancia SQL accesible
3. Configurar Data Factory para copiar las tablas al Data Lake
4. Configurar Databricks y conectar con el Data Lake
5. Construir las tablas de staging con notebooks
6. Construir el modelo dimensional en la capa analytics
7. Conectar PowerBI al modelo y armar el dashboard

Cada paso depende del anterior. Si algo falla en medio, hay que corregirlo antes de avanzar.

---

## 1. Infraestructura en Azure

Creamos un Resource Group llamado `<RESOURCE_GROUP>` en la region Central US, donde se alojan todos los recursos del proyecto.

Los recursos desplegados son:

| Recurso | Nombre | Proposito |
|---|---|---|
| Storage Account (ADLS Gen2) | `<ADLS_STORAGE_ACCOUNT>` | Data Lake central con las 3 capas |
| Data Factory | `<ADF_FACTORY_NAME>` | Ingesta desde SQL al Data Lake |
| Databricks Workspace | `<DATABRICKS_WORKSPACE>` | Procesamiento y modelado |
| Access Connector | `pr-final2026` | Permite a Databricks acceder al Data Lake |

La Storage Account se creo con el hierarchical namespace activado para convertirla en ADLS Gen2. Dentro se creo un container llamado `adventureworks-datalake` con tres carpetas principales: `raw/`, `staging/` y `analytics/`.

---

## 2. Origen de datos: AdventureWorks local

Usamos AdventureWorks, la base de datos de ejemplo de Microsoft. La restauramos a partir del archivo `.bak` en una instancia de SQL Server instalada localmente en una de las maquinas del equipo. Las cinco tablas que nos interesan son:

- `Sales.SalesOrderHeader` - cabeceras de ordenes
- `Sales.SalesOrderDetail` - lineas de detalle por orden
- `Sales.Customer` - clientes (solo IDs)
- `Person.Person` - nombres y datos personales
- `Production.Product` - catalogo de productos

Como la base esta en un SQL Server local y no en la nube, necesitamos un mecanismo para que ADF pueda leerla. Para eso configuramos un **Self-Hosted Integration Runtime**.

### Self-Hosted Integration Runtime

Es un agente que se instala en la maquina donde esta el SQL Server local. Funciona como puente entre ADF (en Azure) y los datos on-premise. Los pasos fueron:

1. Desde ADF Studio, crear un nuevo Integration Runtime de tipo Self-Hosted
2. Copiar la clave de autenticacion generada
3. Descargar e instalar el agente en la PC local
4. Registrar el agente con la clave, para que quede enlazado al ADF
5. Verificar que el estado del IR aparezca como "Running" en ADF

Con el IR activo, ADF ya puede conectarse a la base SQL local como si fuera un origen mas.

---

## 3. Data Factory: ingesta al Data Lake

En ADF creamos los Linked Services:
- Uno para conectar con la instancia SQL de AdventureWorks local, usando el Self-Hosted Integration Runtime
- Otro para escribir en la Storage Account `<ADLS_STORAGE_ACCOUNT>`

Luego creamos cinco datasets de origen (uno por tabla SQL) y cinco datasets de destino (uno por carpeta Parquet en `raw/`).

El pipeline principal se llama `PL_Copy_AdventureWorks_to_RAW` y ejecuta cinco Copy Activities en paralelo, una por cada tabla. La salida es Parquet, con la siguiente organizacion:

```
raw/
├── sales/
│   ├── sales_order_header/
│   ├── sales_order_detail/
│   └── customer/
├── person/
│   └── person/
└── production/
    └── product/
```

La ejecucion se dispara manualmente desde ADF Studio. No configuramos triggers automaticos en esta version.

---

## 4. Databricks: configuracion inicial

Dentro del workspace de Databricks se creo un cluster single-node con runtime 15.4 LTS y auto-stop de 30 minutos para evitar consumo excesivo de creditos.

La conexion con ADLS Gen2 se configuro desde un notebook de configuracion, usando el protocolo `abfss://` apuntando al container `adventureworks-datalake`.

En Unity Catalog creamos:
- Un catalogo: `<DATABRICKS_CATALOG>`
- Dos schemas: `staging_AdventureWorks` y `analytics_AdventureWorks`

Todas las tablas Delta se asocian a su ruta fisica en el Data Lake mediante el atributo `LOCATION` en los CREATE TABLE.

---

## 5. Construccion de la capa staging

Se ejecutaron tres notebooks que leen Parquet desde `raw/`, aplican transformaciones y escriben en Delta dentro del schema `staging_AdventureWorks`:

**`carga_stg_sales_order`** - hace INNER JOIN entre SalesOrderHeader y SalesOrderDetail. Castea los tipos de datos (montos a DECIMAL, flags a BOOLEAN, fechas a DATE) y renombra columnas a snake_case.

**`carga_stg_product`** - lee el catalogo de productos y maneja los nulos (Color y Size a "N/A", Weight a 0.0, ProductSubcategoryID a -1).

**`carga_stg_customer`** - hace LEFT JOIN entre Customer y Person. Se usa LEFT porque los clientes tipo tienda no tienen PersonID y no queremos perderlos. Se arma un campo `full_name` concatenando los nombres y un flag `is_store` para distinguir tiendas de personas.

Todas las tablas staging se escriben con `mode("overwrite")` porque es una carga completa, no incremental.

---

## 6. Construccion del modelo dimensional

Con las tablas staging listas, ejecutamos los notebooks de la capa analytics:

**`carga_dim_date`** - genera la dimension de fechas desde el rango de `order_date` presente en stg_sales_order. Se usa la funcion `sequence()` para crear una fila por dia, con anio, mes, trimestre y dia de la semana. El `date_key` se arma en formato YYYYMMDD como entero para JOINs rapidos.

**`carga_analytics`** - construye las tres dimensiones restantes y la tabla de hechos:
- `dim_product` desde stg_product, renombrando `product_id` a `product_key`
- `dim_customer` desde stg_customer, renombrando `customer_id` a `customer_key`
- `fact_sales` desde stg_sales_order, agregando `date_key` derivado de `order_date`

El modelo final es un esquema estrella con una tabla de hechos y tres dimensiones.

---

## 7. Power BI: dashboard

Desde Databricks creamos un SQL Warehouse que expone las tablas Gold como endpoint SQL.

En PowerBI Desktop usamos la opcion Get Data → Azure Databricks, pegando el Server Hostname y el HTTP Path del SQL Warehouse. La autenticacion se hace con Azure Active Directory.

Las tablas consumidas son solo las de la capa analytics:
- `fact_sales`
- `dim_product`
- `dim_customer`
- `dim_date`

Se establecieron las relaciones entre la tabla de hechos y cada dimension usando las llaves correspondientes.

El dashboard final tiene tres paginas:
- **Analisis General** con los KPIs globales (total ventas, transacciones, margen, ticket promedio)
- **Analisis de Productos** con el top de ventas, costos y margen por producto
- **Analisis de Clientes** con el top de clientes y la segmentacion online/offline

---

## Validacion

Para confirmar que todo esta correctamente cargado, se ejecutan queries de validacion en Databricks:

- `SHOW TABLES IN <DATABRICKS_CATALOG>.staging_AdventureWorks`
- `SHOW TABLES IN <DATABRICKS_CATALOG>.analytics_AdventureWorks`
- Conteos por tabla para verificar volumen
- Chequeo de nulos en las llaves de `fact_sales`

Adicionalmente, se valido visualmente en PowerBI que los numeros del dashboard coincidan con los que aparecen en Databricks.

---

## Notas operativas

El cluster de Databricks y el SQL Warehouse se mantienen apagados cuando no se usan, para evitar consumo innecesario de creditos. Antes de ejecutar los notebooks o refrescar el dashboard es necesario prenderlos, lo que toma entre 3 y 7 minutos.
