# Guion de Presentacion - Proyecto Final Azure

> Duracion estimada: 15-20 minutos (presentacion) + 5-10 minutos (demo) + preguntas
> Formato: Presentacion HTML + diagramas de apoyo + demo en vivo
> Navegacion PPT: flechas del teclado o botones

---

## Pestanas que deben estar abiertas antes de empezar

| # | Pestana | URL / Ubicacion |
|---|---|---|
| 1 | Presentacion | `07_Presentacion/PRESENTACION.html` |
| 2 | Diagrama arquitectura | `ARQUITECTURA_DRAWIO.html` |
| 3 | Modelo de datos | `05_Databricks_Notebooks/MODELO_DATOS.html` |
| 4 | Diagrama notebooks | `05_Databricks_Notebooks/DIAGRAMA_NOTEBOOKS.html` |
| 5 | Azure Portal | Portal → Resource Group <RESOURCE_GROUP> |
| 6 | Databricks Workspace | Launch Workspace desde portal |
| 7 | PowerBI | Dashboard `.pbix` abierto |
| 8 | SQL Editor en Databricks | Para queries en vivo |

---

## BLOQUE 1 (Integrante 1) - Slides 1 a 4

### Slide 1 - Portada (30 seg)

> "Buenos dias/tardes. Vamos a presentar nuestro proyecto final de la especializacion en Azure. Construimos un Data Lakehouse usando AdventureWorks como origen, pasando por Azure Data Factory, Data Lake Gen2, Databricks y finalmente PowerBI para el analisis."

Presentar a los integrantes del equipo.

### Slide 2 - Caso de uso (1 min)

> "Nuestro caso de uso es el analisis comercial de ventas. Partimos de AdventureWorks, una base de datos con informacion de ordenes, productos, clientes y personas. El objetivo es transformar estos datos transaccionales en un modelo analitico que el area comercial pueda explotar en PowerBI."

**Tres bloques del slide:**
1. Fuente OLTP: datos transaccionales
2. Transformacion: limpieza + modelo dimensional
3. Visualizacion: dashboard

### Slide 3 - Arquitectura (2 min) → **CAMBIAR A ARQUITECTURA_DRAWIO.html**

> "Esta es la arquitectura general, pero abrimos el diagrama detallado para explicarla mejor."

**ABRIR pestana 2: ARQUITECTURA_DRAWIO.html**

> "El origen es una base AdventureWorks restaurada localmente en SQL Server. Data Factory se conecta a ese SQL local mediante un Self-Hosted Integration Runtime y copia las tablas a la capa RAW como Parquet. Desde ahi Databricks toma el control: lee raw, construye staging con datos limpios, y luego analytics con el modelo dimensional. Finalmente PowerBI se conecta al SQL Warehouse de Databricks para consumir los datos."

**Puntos a enfatizar mientras se muestra el diagrama:**
- El origen esta on-premise, no en Azure SQL DB
- ADF **solo** hace ingesta (Copy Activity)
- Databricks hace **todas** las transformaciones (RDV, UDV, DDV)
- PowerBI NO se conecta al Data Lake directamente, va via Databricks

**VOLVER a la presentacion**

### Slide 4 - Infraestructura (1-2 min)

> "Desplegamos todos los recursos en un Resource Group llamado <RESOURCE_GROUP> en Central US. Tenemos cuatro recursos: la Storage Account `<ADLS_STORAGE_ACCOUNT>` que actua como Data Lake, Azure Data Factory para la ingesta, el workspace de Databricks para el procesamiento, y un Access Connector que le da permisos a Databricks para leer el Data Lake. Podemos mostrar esto en el portal."

**ABRIR pestana 5: Azure Portal con el Resource Group <RESOURCE_GROUP>**

Mostrar rapidamente los 4 recursos y volver a la presentacion.

---

## BLOQUE 2 (Integrante 2) - Slides 5 a 8

### Slide 5 - Tablas origen (1-2 min)

> "Partimos del archivo .bak de AdventureWorks que descargamos del repositorio oficial de Microsoft. Lo restauramos en una instancia de SQL Server local en una de nuestras maquinas. Identificamos cinco tablas clave: SalesOrderHeader y SalesOrderDetail para las ordenes, Customer con los IDs del cliente, Person con los nombres, y Product para el catalogo."

**Mencionar:**
- `Customer` solo tiene IDs, los nombres estan en `Person` - por eso el JOIN
- La base esta en SQL Server **local**, no en la nube
- Por eso configuramos el **Self-Hosted Integration Runtime** que vimos en clase

**Como explicar Integration Runtime:**
> "El IR es un agente que se instala en la PC donde esta el SQL Server. Actua como puente entre ADF (en Azure) y los datos on-premise. Se registra con una clave y queda funcionando como servicio."

### Slide 6 - Capas Medallion (1-2 min)

> "El Data Lake esta organizado en tres capas. La capa RAW, tambien llamada Bronze o RDV (Raw Data Vault), tiene la copia exacta del origen en Parquet. La capa STAGING, o Silver o UDV (Unified Data Vault), tiene los datos limpios y unidos en formato Delta. Y la capa ANALYTICS, Gold o DDV (Derived Data Vault), tiene el modelo dimensional listo para PowerBI."

**Por que Delta en las capas superiores:**
- Transacciones ACID
- Time travel
- Evolucion de schema

**Si hay tiempo, mencionar:**
- RAW se mantiene como Parquet porque no cambia una vez copiado
- Cada capa se puede reconstruir desde la anterior

### Slide 7 - Notebooks (1-2 min) → **CAMBIAR A DIAGRAMA_NOTEBOOKS.html**

> "Organizamos el trabajo en seis notebooks que se ejecutan en orden. Los mostramos con este diagrama."

**ABRIR pestana 4: DIAGRAMA_NOTEBOOKS.html**

> "El notebook cero, createTablas, crea el DDL de todas las tablas. Los del uno al tres construyen staging: el primero une header con detail, el segundo limpia productos, el tercero une customer con person. El cuatro genera la dimension temporal. Y el cinco construye analytics con fact_sales y las dos dimensiones restantes."

**Si el profe quiere ver codigo, abrir Databricks y mostrar un notebook (recomendado: `carga_stg_sales_order`).**

**VOLVER a la presentacion**

### Slide 8 - Modelo dimensional (2 min) → **CAMBIAR A MODELO_DATOS.html**

> "El resultado es un modelo estrella. Abrimos el detalle."

**ABRIR pestana 3: MODELO_DATOS.html**

> "En el centro tenemos fact_sales con las metricas: quantity, unit_price, discount y line_total. A su alrededor las tres dimensiones: dim_product con atributos como nombre, color y precio; dim_customer con full_name y el flag is_store; y dim_date con anio, mes y trimestre. La tabla de hechos se une con cada dimension usando las llaves product_key, customer_key y date_key."

**Puntos clave:**
- Convencion: dimensiones usan `_key`, fact las referencia con el mismo nombre
- `date_key` en formato YYYYMMDD (entero, JOIN mas rapido)
- Granularidad: una fila por linea de venta

**VOLVER a la presentacion**

---

## BLOQUE 3 (Integrante 3) - Slides 9 a 12

### Slide 9 - Decisiones tecnicas (2 min)

> "Tomamos varias decisiones tecnicas. Usamos Parquet en RAW para preservar el origen y Delta en las capas superiores por sus garantias ACID. Los montos son DECIMAL para precision, no DOUBLE. El JOIN en customer es LEFT para preservar clientes tipo tienda. Y seguimos la convencion Kimball de usar sufijo _id en staging y _key en analytics."

**Mencionar tambien:**
- `LOCATION` explicito en los CREATE TABLE para controlar la ruta fisica
- `date_key` en formato YYYYMMDD como llave numerica eficiente

### Slide 10 - Power BI (2 min) → **CAMBIAR A POWERBI**

> "El dashboard se conecta a Databricks via SQL Warehouse. Tiene tres paginas, se las mostramos."

**ABRIR pestana 7: PowerBI con el dashboard**

**Recorrido sugerido:**

1. **Pagina 1: Analisis General**
   > "Aqui tenemos los KPIs globales: 109.85 millones en total ventas, 31 mil transacciones, 9.37 millones de margen bruto y un ticket promedio de 3.49 mil."
   > "Abajo se puede ver el total de ventas por año y trimestre y el total por mes."

2. **Pagina 2: Analisis de Productos**
   > "En productos vemos 266 productos vendidos, costo total de 100.47 millones y un margen del 8.53 por ciento. El top de productos por venta y el scatter de precio de lista vs costo estandar."

3. **Pagina 3: Analisis de Clientes**
   > "Y en clientes, 19 mil clientes totales, con una distribucion de 29.36 millones en ventas online y 80.49 millones en offline. El treemap muestra los top clientes por volumen."

**Demostrar interactividad:** aplicar algun filtro de año o trimestre para mostrar que los graficos se actualizan.

**VOLVER a la presentacion**

### Slide 11 - Lecciones aprendidas (1-2 min)

> "Salimos con varios aprendizajes. Separar las capas hace el pipeline muy mantenible. Delta es superior a Parquet cuando los datos cambian. Cada herramienta debe hacer lo que hace mejor: ADF para ingesta, Databricks para transformacion. Los tipos de datos importan, especialmente en montos. Y apagar el compute cuando no se usa ahorra creditos."

**Si hay tiempo, mencionar lo que se haria diferente:**
- Automatizar con Airflow
- Carga incremental con watermarks
- Versionamiento Git integrado con el workspace

### Slide 12 - Cierre (30 seg + demo)

> "Eso seria el proyecto. Si tienen preguntas las respondemos ahora, y si quieren podemos hacer un recorrido adicional por el codigo o las queries en Databricks."

---

## DEMO EN VIVO (opcional - 5 a 10 min adicionales)

Si el profe pide ver mas detalles tecnicos:

### 1. Mostrar el Catalog Explorer de Databricks (1 min)

**Ir a pestana 6: Databricks Workspace → Catalog**

> "Aqui esta nuestro catalogo <DATABRICKS_CATALOG> con los dos schemas. En staging_AdventureWorks tenemos las 3 tablas intermedias, y en analytics_AdventureWorks las 4 tablas del modelo dimensional."

Click en `analytics_AdventureWorks.fact_sales` → pestaña "Sample data" para mostrar datos reales.

### 2. Abrir un notebook y explicar (2-3 min)

**Abrir `carga_stg_sales_order` o `carga_stg_customer`** (son los mas interesantes).

> "En este notebook leemos los Parquet de la capa raw, hacemos el JOIN entre las tablas, casteamos los tipos y escribimos en la tabla Delta de staging."

Explicar 2-3 celdas sin entrar en demasiado detalle.

### 3. Ejecutar queries de validacion (2-3 min)

**Abrir SQL Editor (pestana 8)**

**Query 1 - conteo de tablas:**
```sql
SELECT 'fact_sales' AS tabla, COUNT(*) AS filas FROM <DATABRICKS_CATALOG>.analytics_AdventureWorks.fact_sales
UNION ALL
SELECT 'dim_product', COUNT(*) FROM <DATABRICKS_CATALOG>.analytics_AdventureWorks.dim_product
UNION ALL
SELECT 'dim_customer', COUNT(*) FROM <DATABRICKS_CATALOG>.analytics_AdventureWorks.dim_customer
UNION ALL
SELECT 'dim_date', COUNT(*) FROM <DATABRICKS_CATALOG>.analytics_AdventureWorks.dim_date;
```

> "Esto nos confirma que las tablas de la capa analytics tienen datos."

**Query 2 - query de negocio:**
```sql
SELECT 
    d.anio,
    d.trimestre,
    COUNT(DISTINCT f.sales_order_id) AS total_ordenes,
    ROUND(SUM(f.line_total), 2) AS total_ventas
FROM <DATABRICKS_CATALOG>.analytics_AdventureWorks.fact_sales f
JOIN <DATABRICKS_CATALOG>.analytics_AdventureWorks.dim_date d
    ON f.date_key = d.date_key
GROUP BY d.anio, d.trimestre
ORDER BY d.anio, d.trimestre;
```

> "Esta es una query tipica de negocio: ventas por año y trimestre. Muestra que el modelo dimensional funciona."

---

## TIPS GENERALES

**Antes de presentar:**
- Practicar una vez la presentacion completa
- Prender el cluster de Databricks (tarda 3-7 min)
- Prender el SQL Warehouse si se va a hacer demo
- Abrir todas las pestanas antes de empezar
- No cerrar el portal de Azure aunque no se vea aun

**Durante la presentacion:**
- Hablar despacio, con pausas
- Mirar al profe, no a la pantalla
- Dejar que cada integrante hable su bloque completo
- Si alguien se traba, el siguiente retoma
- Si no sabes algo, pasar la pregunta al compañero ("eso lo puede complementar [nombre]")

**Transiciones de pantalla:**
- Avisar cuando se cambia de pestana: "pasamos al diagrama detallado"
- No dejar que la ventana quede en algo que no sea lo que se esta hablando
- Si se pierde la pestana, volver a la presentacion

---

## RESPUESTAS A PREGUNTAS FRECUENTES

Para respuestas detalladas, ver **`PREGUNTAS_RESPUESTAS.md`** que tiene 15 secciones con ~80 preguntas y respuestas posibles.

Las mas importantes que deben saber todos:

| Pregunta | Respuesta corta |
|---|---|
| ¿Por que AdventureWorks? | Publica, gratis, modelo relacional real, volumen suficiente |
| ¿Por que no Azure SQL DB? | El .bak no se puede restaurar directo, quisimos usar IR |
| ¿Por que tres capas? | Medallion: separa crudos, limpios y modelados |
| ¿Delta vs Parquet? | Delta da ACID, time travel, evolucion de schema |
| ¿Por que DECIMAL? | Evita errores de redondeo en montos |
| ¿Escalabilidad? | Databricks escala horizontalmente, Delta soporta TB |
| ¿Automatizacion futura? | Airflow para orquestar todo end-to-end |
| ¿Carga incremental? | Con watermarks sobre ModifiedDate |

---

## CHECKLIST FINAL (antes de entrar a clase)

### 30 min antes
- [ ] Prender compute de Databricks
- [ ] Prender SQL Warehouse
- [ ] Verificar que las tablas analytics tengan datos (SHOW TABLES)
- [ ] Abrir las 8 pestanas en orden
- [ ] Cerrar ventanas de chat, Slack, correos personales

### 5 min antes
- [ ] Volver a la primera slide (Slide 1)
- [ ] Pantalla completa en la presentacion
- [ ] Asegurarse de que el sonido este desactivado
- [ ] Micro funcionando si es presencial/virtual

### Durante
- [ ] Ir al baño antes, no durante
- [ ] Tener agua cerca
- [ ] Reloj/timer visible para controlar tiempo

### Al terminar
- [ ] Apagar compute de Databricks
- [ ] Apagar SQL Warehouse
- [ ] Desconectar PowerBI si esta en DirectQuery
