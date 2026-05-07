> ⚠️ **NOTA HISTÓRICA:** Este documento refleja el plan ORIGINAL del proyecto (datasets de Kaggle sobre redes sociales + marketing). Durante la ejecución, el equipo pivotó a usar la base **AdventureWorks2014** sobre SQL Server local porque ofrece un modelo relacional con joins entre 5 tablas (más adecuado para demostrar el flujo Bronze → Silver → Gold end-to-end). Los datasets de Kaggle quedaron en `data/raw/` como evidencia del scope inicial. El pipeline real opera sobre AdventureWorks. Ver [README.md](../README.md) sección 2 para detalle del cambio.

---

# PROYECTO FINAL - Especialización Azure
## Dashboard PowerBI + DataFactory + DataLake + Databricks
### Tema: Análisis de Redes Sociales para Área Comercial

---

## 1. CASO DE USO

"Desarrollo de un Dashboard con PowerBI que integra datos capturados de redes sociales
y los almacena en un DataLake para el área comercial de las visitas a sus redes sociales"

**Escenario simulado:** Una empresa de marketing digital necesita analizar el rendimiento
de sus campañas en redes sociales y el engagement de sus publicaciones para tomar
decisiones comerciales basadas en datos.

---

## 2. DATASETS (Kaggle - Gratuitos)

### Dataset 1: Marketing Campaign Performance (200,000 filas)
- **URL:** https://www.kaggle.com/datasets/manishabhatt22/marketing-campaign-performance-dataset
- **Licencia:** CC0 Public Domain
- **Columnas (15):**

| Columna | Tipo | Descripción |
|---------|------|-------------|
| Company | string | Empresa que lanza la campaña |
| Campaign_Type | string | Tipo: email, social media, influencer, display, search |
| Target_Audience | string | Audiencia objetivo (ej: women 25-34, men 18-24) |
| Duration | int | Duración de la campaña en días |
| Channels_Used | string | Canales: email, social media, YouTube, Google Ads |
| Conversion_Rate | float | % de conversión |
| Acquisition_Cost | float | Costo de adquisición por cliente |
| ROI | float | Retorno sobre inversión |
| Location | string | Ciudad: New York, Los Angeles, Chicago, Houston, Miami |
| Language | string | Idioma: English, Spanish, French, German, Mandarin |
| Clicks | int | Número de clicks |
| Impressions | int | Número de impresiones |
| Engagement_Score | float | Score de engagement (1-10) |
| Customer_Segment | string | Segmento: tech enthusiasts, fashionistas, foodies, etc. |
| Date | date | Fecha de la campaña |

### Dataset 2: Social Media Engagement 2025 (20,000 filas)
- **URL:** https://www.kaggle.com/datasets/dagaca/social-media-engagement-2025
- **Licencia:** MIT
- **Columnas (22):**

| Columna | Tipo | Descripción |
|---------|------|-------------|
| post_id | int | ID único del post |
| user_id | int | ID único del usuario |
| user_name | string | Nombre del usuario |
| user_gender | string | Género: Male, Female, Other |
| user_age | int | Edad (16-60) |
| followers_count | int | Número de seguidores |
| following_count | int | Número de seguidos |
| account_creation_date | date | Fecha de creación de la cuenta |
| is_verified | bool | Si la cuenta es verificada |
| location | string | Ciudad/región del usuario |
| topic | string | Tema del post (Travel, Food, Fashion, etc.) |
| post_content | string | Contenido del post |
| content_length | int | Largo del contenido en caracteres |
| hashtags | string | Hashtags usados |
| has_media | bool | Si incluye imagen o video |
| post_date | datetime | Fecha y hora del post |
| device | string | Dispositivo (iPhone, Android, etc.) |
| language | string | Idioma del post |
| likes | int | Número de likes |
| comments | int | Número de comentarios |
| shares | int | Número de compartidos |
| engagement_rate | float | (likes + comments + shares) / followers_count |

---

## 3. ARQUITECTURA

```
┌─────────────┐     ┌─────────────┐     ┌──────────────────┐     ┌──────────────────┐     ┌──────────┐
│  KAGGLE      │     │  AZURE DATA │     │  DATA LAKE GEN2  │     │ AZURE DATABRICKS │     │ POWER BI │
│  (CSV files) │────>│  FACTORY    │────>│                  │────>│                  │────>│ DASHBOARD│
│              │     │  (Copy      │     │  RAW (CSV)       │     │  RDV (Bronze)    │     │          │
│  - campaigns │     │   Activity) │     │  Silver (Delta)  │<────│  UDV (Silver)    │     │          │
│  - engagement│     │             │     │  Gold (Delta)    │     │  DDV (Gold)      │     │          │
└─────────────┘     └─────────────┘     └──────────────────┘     └──────────────────┘     └──────────┘
```

### Flujo de datos paso a paso:
1. **Descarga manual** de CSVs desde Kaggle
2. **ADF Copy Activity** sube CSVs a Data Lake RAW (ingesta)
3. **Databricks Notebook (RDV/Bronze)** lee CSV crudos desde ADLS Gen2
4. **Databricks Notebook (UDV/Silver)** limpia, estandariza y escribe Delta tables
5. **Databricks Notebook (DDV/Gold)** agrega KPIs y tablas para BI
6. **PowerBI** se conecta a Databricks via SQL Warehouse / Partner Connect

### Conceptos clave de Databricks:
- **RDV (Raw Data Vault / Bronze):** Datos crudos sin transformar, tal como vienen del origen
- **UDV (Unified Data Vault / Silver):** Datos limpios, estandarizados, deduplicados
- **DDV (Derived Data Vault / Gold):** Datos agregados, KPIs, tablas listas para reportes
- **Unity Catalog:** Gobernanza de datos (catalogo, esquemas, permisos)
- **Delta Tables:** Formato optimizado sobre Parquet con versionado y ACID
- **SQL Warehouse:** Endpoint SQL para que PowerBI consulte las tablas Gold

---

## 4. BLOQUES DE APRENDIZAJE CUBIERTOS

| # | Bloque | Cómo se aplica |
|---|--------|----------------|
| 1 | Azure Data Factory | Copy Activity para ingesta de CSV a Data Lake |
| 2 | Data Lake Gen2 | Almacenamiento central (RAW + Delta tables Silver/Gold) |
| 3 | Azure Databricks | Notebooks PySpark: RDV → UDV → DDV (Bronze/Silver/Gold) |
| 4 | Unity Catalog | Gobernanza: catalogo, esquemas, permisos |
| 5 | PowerBI | Dashboard interactivo conectado a Databricks |

---

## 5. MODELO DE DATOS EN DATABRICKS

### Catalogo en Unity Catalog:
```
proyecto_final (catalogo)
├── bronze (esquema)
│   ├── raw_campaigns       ← CSV leido sin cambios
│   └── raw_engagement      ← CSV leido sin cambios
├── silver (esquema)
│   ├── campaigns_clean     ← Limpio: sin $, duracion como INT, tipos correctos
│   └── engagement_clean    ← Limpio: booleanos convertidos, sin post_content
└── gold (esquema)
    ├── kpi_campaigns       ← ROI por tipo, conversion por canal, etc.
    ├── kpi_engagement      ← Engagement por topic, device, etc.
    └── resumen_ejecutivo   ← Metricas consolidadas para dashboard
```

### Transformaciones Silver (UDV):
- Campaigns: limpiar `$` y comas de Acquisition_Cost, extraer numero de Duration
- Engagement: convertir is_verified/has_media a booleano, excluir post_content

### Agregaciones Gold (DDV):
- ROI promedio por tipo de campana y canal
- Engagement rate por tema, dispositivo, genero
- KPIs mensuales consolidados

---

## 6. DIVISIÓN DE TRABAJO (3 integrantes, ~2 semanas restantes)

### Integrante 1 (Edgardo): Infraestructura + ADF + Data Lake
- Crear infraestructura Azure (Storage ADLS Gen2, ADF, Databricks workspace)
- Subir CSVs a Data Lake RAW via ADF Copy Activity
- Crear Linked Services, Datasets y Pipeline en ADF
- Configurar conexion ADLS Gen2 en Databricks
- Documentar arquitectura y pasos de ejecucion

### Integrante 2: Databricks Notebooks (RDV → UDV → DDV)
- Crear cluster de computo en Databricks
- Configurar Unity Catalog (catalogo, esquemas bronze/silver/gold)
- Notebook Bronze (RDV): leer CSV crudos desde ADLS Gen2
- Notebook Silver (UDV): limpieza, estandarizacion, Delta tables
- Notebook Gold (DDV): agregaciones, KPIs, tablas para PowerBI
- Documentar modelo de datos y transformaciones

### Integrante 3: PowerBI + Presentación
- Conectar PowerBI a Databricks (SQL Warehouse / Partner Connect)
- Diseñar dashboard con KPIs principales (3 paginas)
- Crear visualizaciones (gráficos, filtros, slicers)
- Preparar presentación final
- Documentar lecciones aprendidas

### Trabajo conjunto (los 3):
- Definir métricas y KPIs del dashboard
- Revisión y pruebas end-to-end
- Ensayo de presentación

---

## 7. FASES DEL PROYECTO

### FASE 1: Infraestructura + Ingesta
- [ ] Crear infraestructura Azure (Storage, ADF, Databricks workspace)
- [ ] Subir CSVs a Data Lake RAW via ADF
- [ ] Configurar Databricks: cluster, Unity Catalog, conexion a ADLS Gen2

### FASE 2: Databricks Notebooks (RDV → UDV → DDV)
- [ ] Notebook Bronze: leer CSVs crudos desde ADLS Gen2
- [ ] Notebook Silver: limpieza + estandarizacion → Delta tables
- [ ] Notebook Gold: agregaciones + KPIs → tablas para PowerBI
- [ ] Validar datos en cada capa

### FASE 3: Dashboard + Entrega
- [ ] Conectar PowerBI a Databricks SQL Warehouse
- [ ] Crear dashboard con metricas (3 paginas)
- [ ] Documentacion (arquitectura, modelo, pasos, lecciones)
- [ ] Presentacion grupal

---

## 8. ENTREGABLES

| Entregable | Responsable | Carpeta |
|------------|-------------|---------|
| Arquitectura (diagrama HTML) | Integrante 1 | raiz/ |
| Modelo de datos (Unity Catalog) | Integrante 2 | 05_Databricks_Notebooks/ |
| Pasos de ejecucion (guia) | Integrante 1 | 01_Documentacion/ |
| Dashboard PowerBI | Integrante 3 | 06_PowerBI/ |
| Lecciones aprendidas | Integrante 3 | 07_Presentacion/ |
| Presentacion final | Los 3 | 07_Presentacion/ |

---

## 9. ESTRUCTURA DE CARPETAS

```
ProyectoFinal_Azure/
├── 01_Documentacion/              ← Plan, arquitectura, guia de ejecucion
├── 02_Datos/
│   └── raw/                       ← CSVs descargados de Kaggle
├── 03_Infraestructura/            ← Scripts PowerShell (Azure CLI)
├── 04_ADF_Pipelines/              ← Guia de configuracion ADF (Copy Activity)
├── 05_Databricks_Notebooks/       ← Notebooks PySpark (Bronze/Silver/Gold)
├── 06_PowerBI/                    ← Archivo .pbix del dashboard
└── 07_Presentacion/               ← PPT + lecciones aprendidas
```

---

## 10. KPIs PROPUESTOS PARA EL DASHBOARD

### De Campañas (Dataset 1):
- ROI promedio por tipo de campaña
- Tasa de conversión por canal
- Costo de adquisición por segmento de cliente
- Clicks e Impressions por ubicación
- Engagement Score por audiencia objetivo
- Tendencia temporal de ROI

### De Engagement (Dataset 2):
- Engagement rate promedio por tema (topic)
- Likes/Comments/Shares por dispositivo
- Usuarios verificados vs no verificados
- Distribución por género y edad
- Mejores horarios de publicación
- Contenido con media vs sin media
