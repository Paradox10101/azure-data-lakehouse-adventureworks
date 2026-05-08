# Division de Trabajo - Proyecto Final Azure
## 3 Integrantes | ~2 semanas restantes

> Nota: Los 3 integrantes tienen la misma experiencia (misma especializacion Azure, mismos talleres).
> La division es por eficiencia y paralelismo, no por nivel de conocimiento.

---

## HERRAMIENTAS DEL PROYECTO

| Herramienta | Para que se usa | Quien la usa |
|-------------|-----------------|--------------|
| Azure Data Lake Gen2 | Almacenamiento central (RAW + Delta tables) | Int. 1 |
| Azure Data Factory | Ingesta: Copy Activity CSV → Data Lake RAW | Int. 1 |
| Azure Databricks | Procesamiento: Notebooks PySpark (RDV/UDV/DDV) | Int. 2 |
| Unity Catalog | Gobernanza: catalogo, esquemas, permisos | Int. 2 |
| PowerBI Desktop | Dashboard interactivo con KPIs | Int. 3 |
| Python / PySpark | Notebooks de transformacion en Databricks | Int. 2 |
| Azure CLI / PowerShell | Creacion de infraestructura | Int. 1 |
| Kaggle | Fuente de datasets gratuitos | Todos |

---

## LO QUE YA ESTA HECHO (Edgardo)

| # | Tarea | Archivo |
|---|-------|---------|
| 1 | Estructura de carpetas del proyecto | ProyectoFinal_Azure/ |
| 2 | Plan del proyecto completo | 01_Documentacion/PLAN_PROYECTO.md |
| 3 | Datasets descargados y validados | 02_Datos/raw/*.csv |
| 4 | Analisis exploratorio en notebook | 02_Datos/analisis_datasets.ipynb |
| 5 | Diagrama de arquitectura (con Databricks) | ARQUITECTURA_DRAWIO.html (final AdventureWorks). El `_LEGACY_ARQUITECTURA_KAGGLE_OBSOLETA.html` queda como evidencia del scope original abandonado. |
| 6 | Division de trabajo | Este documento |

---

## LO QUE FALTA (dividido equitativamente)

### INTEGRANTE 1 (Edgardo): Infraestructura Azure + ADF + Data Lake

| # | Tarea | Detalle | Tiempo est. |
|---|-------|---------|-------------|
| 1 | Crear infraestructura | Resource Group, Storage Account (ADLS Gen2), ADF | 1 hora |
| 2 | Crear carpetas en Data Lake | raw/campaigns/, raw/engagement/ | 15 min |
| 3 | Crear Databricks workspace | Desde Azure Portal | 30 min |
| 4 | Subir CSVs a Data Lake RAW | Via ADF Copy Activity o Azure CLI | 30 min |
| 5 | Configurar ADF | Linked Services + Datasets + Pipeline de copia | 1.5 horas |
| 6 | Conexion Databricks ↔ ADLS Gen2 | Montar storage o usar abfss:// | 1 hora |
| 7 | Documentar arquitectura | Guia de pasos de ejecucion | 2 horas |

**Total estimado: ~7 horas**

**Entregables:**
- Scripts PowerShell de infraestructura (03_Infraestructura/)
- Guia de configuracion ADF (04_ADF_Pipelines/)
- Guia de pasos de ejecucion (01_Documentacion/)

---

### INTEGRANTE 2: Azure Databricks (Notebooks RDV → UDV → DDV)

| # | Tarea | Detalle | Tiempo est. |
|---|-------|---------|-------------|
| 1 | Crear cluster de computo | Cluster small/single-node para el proyecto | 30 min |
| 2 | Configurar Unity Catalog | Catalogo: proyecto_final, esquemas: bronze, silver, gold | 1 hora |
| 3 | Notebook Bronze (RDV) | Leer CSVs crudos desde ADLS Gen2, crear tablas bronze | 1.5 horas |
| 4 | Notebook Silver (UDV) | Limpiar datos, estandarizar tipos, crear Delta tables silver | 2 horas |
| 5 | Notebook Gold (DDV) | Agregaciones, KPIs, tablas listas para PowerBI | 2 horas |
| 6 | Validar datos en cada capa | Queries de conteo y calidad por capa | 1 hora |
| 7 | Documentar modelo de datos | Estructura del catalogo + transformaciones aplicadas | 1.5 horas |

**Total estimado: ~10 horas**

**Entregables:**
- Notebooks exportados (05_Databricks_Notebooks/)
  - 01_bronze_ingestion.py (RDV)
  - 02_silver_cleaning.py (UDV)
  - 03_gold_aggregations.py (DDV)
- Documentacion del modelo de datos (01_Documentacion/)

**Transformaciones Silver (UDV):**
- Campaigns: limpiar $ y comas de Acquisition_Cost, extraer numero de Duration ("30 days" → 30)
- Engagement: convertir is_verified/has_media (True/False texto → booleano), excluir post_content
- Ambos: cast tipos de datos correctos, filtrar nulos

**Agregaciones Gold (DDV):**
- kpi_campaigns: ROI promedio por tipo de campana, conversion por canal, costo por segmento
- kpi_engagement: engagement rate por tema, likes/shares por dispositivo, verificados vs no
- resumen_ejecutivo: metricas consolidadas para dashboard

---

### INTEGRANTE 3: PowerBI Dashboard + Presentacion

| # | Tarea | Detalle | Tiempo est. |
|---|-------|---------|-------------|
| 1 | Conectar PowerBI a Databricks | Via SQL Warehouse / Partner Connect / ODBC | 1 hora |
| 2 | Modelo de datos en PowerBI | Relaciones entre tablas Gold | 1 hora |
| 3 | Pagina 1: KPIs de Campanas | ROI, conversion, clicks, impressions por tipo | 2 horas |
| 4 | Pagina 2: Engagement Social | Likes, comments, shares por topic, device | 2 horas |
| 5 | Pagina 3: Resumen ejecutivo | KPIs principales, filtros globales | 1.5 horas |
| 6 | Diseno visual y filtros | Slicers de fecha, campana, ubicacion | 1 hora |
| 7 | Documentar lecciones aprendidas | Problemas encontrados y soluciones | 1 hora |
| 8 | Preparar presentacion | PPT/slides para la exposicion grupal | 2 horas |

**Total estimado: ~11 horas**

**Entregables:**
- Archivo .pbix (06_PowerBI/)
- Lecciones aprendidas (07_Presentacion/)
- Presentacion final (07_Presentacion/)

---

## DEPENDENCIAS (orden de trabajo)

```
Int.1: Infraestructura → ADF Copy → CSVs en Data Lake RAW
                                            ↓
Int.2:            Crear cluster → Notebooks Bronze → Silver → Gold (Delta tables)
                                                                    ↓
Int.3:                                          Conectar PowerBI → Dashboard
```

- Int. 2 depende de que Int. 1 tenga los CSVs en Data Lake RAW
- Int. 3 depende de que Int. 2 tenga las tablas Gold listas en Databricks
- MIENTRAS TANTO: Int. 2 puede crear el cluster y Unity Catalog, Int. 3 puede disenar el layout

---

## COMUNICACION

- Compartir acceso al Resource Group de Azure (los 3 deben tener acceso)
- Compartir acceso al Databricks workspace
- Usar este repositorio para scripts y documentacion
- Avisar por WhatsApp cuando cada fase este lista
