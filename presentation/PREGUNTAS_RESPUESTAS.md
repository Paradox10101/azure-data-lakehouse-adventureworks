# Banco de Preguntas y Respuestas

> Preguntas que el profesor podria hacer. Cualquier integrante del equipo debe poder responder cualquiera de estas.

---

## 1. ARQUITECTURA Y CASO DE USO

### ¿Cual fue el caso de uso que eligieron?
Analisis comercial de ventas usando AdventureWorks, una base de datos publica de Microsoft. El objetivo es tomar datos transaccionales y transformarlos en un modelo analitico consumible por PowerBI.

### ¿Por que AdventureWorks?
Es una base de datos publica, gratuita, con un modelo relacional real. Tiene volumen suficiente (200K+ registros) para demostrar procesamiento en Spark y permite aplicar transformaciones como JOINs y limpieza de datos.

### ¿Por que no usaron datos reales de una empresa?
No teniamos acceso a datos reales con autorizacion. AdventureWorks simula un caso de negocio real (bicicletas) con suficiente complejidad para demostrar todas las capacidades.

### ¿Como funciona el flujo de datos end-to-end?
Azure SQL DB → ADF (Copy Activity) → Data Lake RAW → Databricks (staging + analytics) → PowerBI via SQL Warehouse.

### ¿Cuantos bloques del curso cubrieron?
Cuatro: Data Factory, Data Lake Gen2, Databricks (con Unity Catalog) y PowerBI. El curso pedia minimo tres.

---

## 2. ARQUITECTURA MEDALLION / DATA VAULT

### ¿Que es la arquitectura medallion?
Una forma de organizar el Data Lake en tres capas: Bronze (raw), Silver (limpio) y Gold (modelado). Cada capa tiene un proposito y se puede reconstruir desde la anterior.

### ¿Que significa RDV, UDV, DDV?
- **RDV (Raw Data Vault):** datos crudos sin transformar = Bronze
- **UDV (Unified Data Vault):** datos limpios y unificados = Silver
- **DDV (Derived Data Vault):** datos modelados para analisis = Gold

### ¿Por que tres capas y no dos?
Separacion de responsabilidades. RAW preserva el origen intacto, staging tiene datos limpios reutilizables, y analytics tiene el modelo dimensional. Si algo falla en analytics no tocamos raw ni staging.

### ¿Por que Parquet en raw y Delta en las otras capas?
Parquet es un formato columnar eficiente, perfecto para datos que no cambian (la copia del origen). Delta agrega ACID transactions, time travel y evolucion de schema, util en capas que se actualizan.

---

## 3. DATA FACTORY (ADF)

### ¿Por que solo usaron ADF para copiar y no para transformar?
Por responsabilidad unica: ADF es excelente para ingesta y orquestacion, pero para transformaciones complejas Databricks con PySpark es mas potente y escalable. Ademas, las tablas Delta nativas de Databricks dan mas control.

### ¿Por que no usaron Data Flows de ADF?
Probamos Data Flows en un taller anterior y tienen limitaciones: funciones faltantes (como daysBetween), errores de sintaxis entre Pipeline y Data Flow, y menos control que PySpark. En Databricks tenemos Spark completo.

### ¿Que es Copy Activity?
La actividad de ADF que copia datos de un origen a un destino. En nuestro caso copia tablas SQL Server a Parquet en ADLS Gen2.

### ¿Cuantas Copy Activities tienen?
Cinco, una por cada tabla origen: SalesOrderHeader, SalesOrderDetail, Customer, Person y Product. Corren en paralelo porque no dependen entre si.

---

## 4. DATA LAKE Y STORAGE

### ¿Que es ADLS Gen2?
Azure Data Lake Storage Gen2. Es una cuenta de almacenamiento con hierarchical namespace activado, lo que la convierte en un Data Lake optimizado para big data.

### ¿Cual es la diferencia entre Blob Storage y ADLS Gen2?
ADLS Gen2 tiene hierarchical namespace (carpetas reales, no simuladas con prefijos), mejor performance para analytics y compatibilidad con Hadoop/Spark.

### ¿Como se organiza la estructura de carpetas?
```
adventureworks-datalake/
├── raw/       (sales/, production/, person/)
├── staging/   (stg_*)
└── analytics/ (fact_*, dim_*)
```

### ¿Como se conecta Databricks al Data Lake?
Via el Access Connector y el protocolo `abfss://`. El connector otorga a Databricks permisos para leer y escribir en el container.

---

## 5. DATABRICKS

### ¿Que es Databricks?
Una plataforma de analytics basada en Apache Spark, optimizada para Azure. Permite ejecutar notebooks en Python, SQL, Scala sobre clusters de computo.

### ¿Que es Unity Catalog?
El sistema de gobernanza de Databricks. Organiza los datos en catalogos → schemas (bases de datos) → tablas. Centraliza permisos, lineage y metadata.

### ¿Cuantos notebooks tienen?
Seis: un DDL que crea todas las tablas, tres de staging (sales_order, product, customer), uno de dim_date y uno de analytics que construye fact_sales y las dimensiones restantes.

### ¿Por que separar en tantos notebooks?
Modularidad. Si falla uno, solo reejecutamos ese. Facilita debugging, mantenimiento y permite que distintas personas trabajen en paralelo.

### ¿Que es el compute cluster?
El recurso de procesamiento que ejecuta los notebooks. Nosotros usamos un Single Node con `Standard_DS3_v2`, suficiente para este volumen. Tiene auto-stop de 30 minutos para ahorrar creditos.

### ¿Que es el SQL Warehouse?
Un endpoint SQL optimizado para consultas analiticas. Es lo que PowerBI usa para conectarse a Databricks y consumir las tablas Gold.

---

## 6. MODELO DE DATOS

### ¿Que tipo de modelo usaron?
Un modelo estrella (star schema): una tabla de hechos central (`fact_sales`) con tres dimensiones alrededor (`dim_product`, `dim_customer`, `dim_date`).

### ¿Por que estrella y no copo de nieve?
El esquema estrella es mas simple, tiene mejor performance en queries analiticas y es la recomendacion de Kimball para data marts.

### ¿Que metricas tiene fact_sales?
quantity, unit_price, discount, line_total. Son las medidas que se pueden agregar (sumar, promediar) en PowerBI.

### ¿Que son las foreign keys de fact_sales?
date_key, customer_key y product_key. Cada una une con su dimension correspondiente.

### ¿Por que dim_date se genera por codigo y no viene de SQL?
AdventureWorks no tiene tabla calendario. La generamos con `sequence()` basandonos en el rango de fechas de las ordenes (min y max de order_date).

### ¿Cual es el rango de fechas de dim_date?
Desde la orden mas antigua hasta la mas nueva en stg_sales_order, con una fila por cada dia.

### ¿Por que date_key en formato YYYYMMDD?
Es un entero, entonces los JOINs son mas rapidos que comparar fechas directamente. Es una practica estandar en data warehousing.

---

## 7. TRANSFORMACIONES Y JOINS

### ¿Por que INNER JOIN entre SalesOrderHeader y SalesOrderDetail?
Solo nos interesan ordenes que tengan detalle. Si una orden no tiene lineas, no aporta al analisis de ventas.

### ¿Por que LEFT JOIN entre Customer y Person?
Porque hay clientes tipo tienda (StoreID no nulo) que no tienen PersonID. Con INNER JOIN los perderiamos. Con LEFT los preservamos, solo que sus campos de nombre quedan vacios.

### ¿Como diferencian clientes individuales de tiendas?
Con el flag `is_store`. Si el cliente tiene StoreID = True (es tienda), si es null = False (persona individual).

### ¿Como limpian los nulos en Product?
Color null → "N/A", Size null → "N/A", Weight null → 0.0, ProductSubcategoryID null → -1. Asi PowerBI no muestra "(en blanco)" en los reportes.

### ¿Por que DECIMAL y no DOUBLE para los montos?
DOUBLE tiene errores de redondeo inherentes a los flotantes. DECIMAL almacena los valores exactos, critico para calculos financieros.

### ¿Que es `mergeSchema=true`?
Permite que la tabla Delta acepte cambios en el schema cuando se sobreescribe, por ejemplo si agregamos una columna nueva.

---

## 8. CONVENCIONES Y BUENAS PRACTICAS

### ¿Por que usan `_id` en staging y `_key` en analytics?
Convencion de Kimball para modelo dimensional. `_id` es el identificador del sistema origen (OLTP), `_key` es la llave usada en el Data Warehouse. Separa conceptos.

### ¿Por que snake_case en los nombres de columnas?
Estandar en PySpark y SQL. PascalCase (SalesOrderID) es convencion de SQL Server, snake_case (sales_order_id) es mas legible y evita problemas con case sensitivity.

### ¿Por que LOCATION explicito en CREATE TABLE?
Para controlar donde se guardan los archivos fisicos en el Data Lake. Sin LOCATION, Databricks usa una ubicacion default interna.

### ¿Que es `overwrite` mode?
Reemplaza toda la tabla cada vez que corre el notebook. Es una carga completa, no incremental. Apropiado para proyectos de batch donde no se requiere historia.

---

## 9. POWER BI

### ¿Como se conecta PowerBI a Databricks?
Get Data → Azure Databricks → se pega el Server Hostname y HTTP Path del SQL Warehouse. Autenticacion con Azure Active Directory o Personal Access Token.

### ¿DirectQuery o Import?
Import para mejor performance con volumenes pequenos/medianos. DirectQuery si necesitamos data en tiempo real. Para este proyecto usamos Import.

### ¿Que tablas consume PowerBI del Data Lake?
Solo las de la capa Gold (analytics): fact_sales, dim_product, dim_customer, dim_date. No accede directamente a raw ni staging.

### ¿Cuantas paginas tiene el dashboard?
Tres paginas: Analisis General (KPIs globales de ventas), Analisis de Productos (top productos, margenes, precio vs costo) y Analisis de Clientes (segmentacion online/offline, top clientes por volumen).

### ¿Que KPIs principales muestra el dashboard?
- **General:** Total Ventas $109.85M, 31K transacciones, margen bruto $9.37M, ticket promedio $3.49K
- **Productos:** 266 productos vendidos, costo total $100.47M, 8.53% de margen
- **Clientes:** 19K clientes totales, $29.36M online vs $80.49M offline

---

## 10. DECISIONES Y LECCIONES

### ¿Que harian diferente?
- Implementar un Workflow de Databricks para orquestar los notebooks automaticamente
- Agregar tests de calidad de datos entre capas
- Incluir carga incremental usando la columna ModifiedDate de AdventureWorks

### ¿Cuanto tiempo tomo el proyecto?
Aproximadamente tres semanas repartidas entre todos los integrantes del equipo.

### ¿Que fue lo mas dificil?
Entender la integracion entre Databricks y ADLS Gen2, y configurar correctamente Unity Catalog. Tambien debuggear los JOINs en PySpark cuando los datos no coincidian.

### ¿Que aprendieron?
- Separar responsabilidades por capa hace el pipeline mantenible
- Cada herramienta debe hacer lo que hace mejor
- Los tipos de datos importan mucho, especialmente en montos
- Apagar el compute ahorra muchos creditos

### ¿Como escalaria si los datos crecen 100x?
Databricks escala horizontalmente agregando nodos al cluster. Delta Lake maneja terabytes sin problema. ADF tambien escala automaticamente. La arquitectura es la misma, solo aumentan los recursos.

---

## 11. PREGUNTAS TRAMPOSAS

### ¿Cuanto costaria esto en produccion?
Depende del volumen y frecuencia. Con compute apagado cuando no se usa, para este volumen serian entre 50-150 USD al mes. En produccion con cargas 24/7 podria ser 500-2000 USD/mes.

### ¿Por que no usaron Synapse Analytics?
Synapse y Databricks son competidores. Databricks tiene mejor integracion con Spark, Delta Lake y Unity Catalog. El curso se enfoco en Databricks.

### ¿Podrian haber usado solo SQL Database sin Data Lake?
Si, pero se perderia la ventaja del Data Lake: almacenamiento barato, separacion compute/storage, flexibilidad para otros workloads (ML, ad-hoc queries, etc).

### ¿Que pasa si cambia el schema de AdventureWorks?
ADF Copy Activity detectaria los cambios. En Databricks, `mergeSchema=true` permite adaptarse sin romper. Igual deberiamos revisar los JOINs y transformaciones.

### ¿Como manejarian cargas incrementales?
Con una columna watermark (ModifiedDate de AdventureWorks). Se guarda el ultimo valor procesado y solo se cargan registros con ModifiedDate > watermark. Lo vimos en el Taller 3.

### ¿Donde esta alojada la base de datos AdventureWorks?
En una instancia de SQL Server local instalada en una de nuestras maquinas. Descargamos el archivo .bak del repositorio oficial de Microsoft y lo restauramos localmente.

### ¿Por que no restauraron AdventureWorks en Azure SQL Database?
Azure SQL Database no soporta restaurar archivos .bak directamente, solo BACPAC. Podiamos importar un BACPAC pero el flujo local con Integration Runtime fue mas rapido y nos permitio demostrar esa capacidad de ADF que vimos en clase.

### ¿Como conecta ADF con un SQL Server local?
Con un Self-Hosted Integration Runtime. Es un agente que se instala en la maquina donde esta el SQL Server. Actua como puente entre ADF (que vive en Azure) y los datos on-premise.

### ¿Como se configura el Integration Runtime?
Desde ADF Studio se crea un nuevo IR de tipo Self-Hosted, se copia la clave de autenticacion generada, se descarga e instala el agente en la PC local, y se registra con esa clave. Cuando queda enlazado aparece como "Running" en ADF.

### ¿Por que no usaron una base de datos real (BACPAC)?
El archivo .bak de AdventureWorks lo restauramos localmente. La alternativa era usar el BACPAC para importar a Azure SQL DB, pero restaurar en local y usar IR fue la via mas directa y nos ayudo a cubrir el tema de Integration Runtime.

---

## 12. UNITY CATALOG (detalle)

### ¿Que es exactamente Unity Catalog?
Es el sistema de gobernanza de datos de Databricks. Organiza los datos en una jerarquia: catalogo → schema → tabla. Centraliza los permisos, el lineage (de donde viene cada dato) y la metadata.

### ¿Como esta organizado en nuestro proyecto?
Un catalogo llamado `<DATABRICKS_CATALOG>` con dos schemas: `staging_AdventureWorks` (3 tablas silver) y `analytics_AdventureWorks` (4 tablas gold).

### ¿Que ventajas tiene sobre el metastore tradicional (Hive)?
- Permisos a nivel de columna, no solo tabla
- Lineage automatico entre tablas
- Busqueda global de tablas en todos los workspaces
- Integracion con herramientas externas (PowerBI, DBT, etc.)

### ¿Para que sirve el Access Connector de Databricks?
Es el recurso de Azure que le da permisos a Databricks para leer el Data Lake. Usa la identidad administrada de Azure, no claves.

---

## 13. AUTOMATIZACION Y DEPLOY

### ¿Como ejecutan el pipeline actualmente?
Manualmente. Un integrante del equipo prende el cluster y ejecuta los seis notebooks en orden desde el workspace de Databricks.

### ¿Que significa "automatizar la ejecucion"?
Configurar una herramienta como Airflow para que los notebooks se ejecuten solos en un horario programado, sin intervencion manual. Por ejemplo, una carga diaria a las 2 AM.

### ¿Automatizar significa inicializar todo desde cero?
No. La infraestructura (Storage, Databricks, ADF) ya existe. La automatizacion es para la ejecucion recurrente del flujo de datos: prender cluster, correr notebooks en orden, apagar cluster. Todos los dias, sin que alguien tenga que dar "Run".

### ¿Que es Airflow?
Es un orquestador de workflows escrito en Python. Se definen DAGs (Directed Acyclic Graphs) que indican el orden de ejecucion de las tareas y sus dependencias. En un taller previo lo usamos para orquestar pipelines de ADF.

### ¿Diferencia entre Airflow y Databricks Workflows?
Airflow es una herramienta externa que orquesta cualquier cosa (Databricks, APIs, SQL, etc.). Databricks Workflows es la funcionalidad nativa de Databricks, limitada a recursos internos pero mas simple de configurar.

### ¿Que es CI/CD?
Continuous Integration / Continuous Delivery. Es el proceso de automatizar pruebas y despliegue de codigo. Cuando alguien hace push a Git con cambios en un notebook, una herramienta como GitHub Actions ejecuta tests y despliega automaticamente al workspace.

### ¿Entonces CI/CD es solo versionar?
No. Versionar con Git es parte del CI (control de codigo). El CI/CD completo incluye: ejecutar tests automaticos cuando se hace push, y desplegar al ambiente destino automaticamente si los tests pasan.

### ¿Cual es la diferencia entre "orquestar" (Airflow) y "desplegar" (CI/CD)?
- **Orquestar:** correr el codigo que ya existe, en el orden correcto, a la hora correcta.
- **Desplegar:** subir el codigo nuevo o modificado al ambiente (Databricks workspace).

Son complementarios: CI/CD publica los notebooks, Airflow los ejecuta.

### ¿Hicieron CI/CD o Airflow en este proyecto?
No, todo es manual. Por eso lo mencionamos como trabajo futuro en las lecciones aprendidas.

---

## 14. FLUJO DE CARGA Y ACTUALIZACION DE DATOS

### ¿Como se actualiza la capa RAW?
Manualmente desde ADF Studio. Abrimos el pipeline `PL_Copy_AdventureWorks_to_RAW` y le damos "Debug" o "Trigger now". ADF se encarga de copiar las 5 tablas de SQL Server a Parquet en la capa raw.

### ¿Podria ser automatico en ADF?
Si. ADF tiene tres tipos de triggers:
- **Schedule Trigger:** ejecucion programada (ej: todos los dias a las 2 AM)
- **Tumbling Window:** ventanas fijas de tiempo, ideal para carga incremental
- **Event Trigger:** se dispara cuando llega un archivo nuevo a un blob

Si configuraramos un Schedule Trigger, ADF se ejecutaria solo sin intervencion manual.

### ¿Que pasa despues de actualizar RAW?
Databricks tiene que ejecutar los seis notebooks en orden para que las capas staging y analytics se actualicen. Hoy esto tambien es manual: alguien prende el cluster y ejecuta los notebooks.

### ¿Por que tienen que correr todos los notebooks otra vez?
Porque usamos `mode("overwrite")` en las escrituras. Cada notebook reemplaza la tabla completa con los datos actualizados de la capa anterior. No hay logica incremental, es una carga completa cada vez.

### ¿Y si quisieran automatizar todo el flujo end-to-end?
Usariamos Airflow como orquestador maestro. Un DAG que primero dispare el pipeline de ADF, espere a que termine, y luego ejecute los notebooks de Databricks en orden.

```
Airflow DAG:
  1. Trigger pipeline ADF (actualiza RAW)
  2. Esperar a que ADF termine
  3. Ejecutar carga_stg_sales_order
  4. Ejecutar carga_stg_product
  5. Ejecutar carga_stg_customer
  6. Ejecutar carga_dim_date
  7. Ejecutar carga_analytics
```

### ¿Es eficiente reprocesar todo cada vez?
Para este volumen si. Pero no escala con millones de filas. Por eso en las lecciones aprendidas mencionamos la carga incremental como mejora: usar la columna `ModifiedDate` de AdventureWorks con watermarks para procesar solo los registros nuevos o modificados.

### ¿Que es un watermark?
Una marca de tiempo que indica "hasta cuando procesamos la ultima vez". En la siguiente ejecucion, solo se traen registros con `ModifiedDate` mayor al watermark. Lo vimos en un taller previo.

### ¿La infraestructura tambien se automatiza?
Eso es otra cosa distinta, se llama Infrastructure as Code (Terraform, ARM templates). No esta en nuestro alcance. La infraestructura la creamos una sola vez manualmente desde el portal.

---

## 15. RESPUESTAS CORTAS DE EMERGENCIA

Si no sabes algo, responde asi (honestamente pero sin quedar mal):

- **"Esa decision la tomamos en equipo, podria complementar [nombre del compañero]"**
- **"Es una buena pregunta, lo investigariamos para mejorar la solucion"**
- **"En nuestro alcance actual no lo implementamos, pero seria el siguiente paso"**
- **"Dependemos del comportamiento de Databricks en ese punto, no memorizamos el detalle"**

**NUNCA inventes respuestas tecnicas. Mejor decir "no recuerdo el detalle exacto" que dar una respuesta incorrecta.**
