# Azure Data Lakehouse — Especialización Azure Data Engineer (DMC)

[![Azure](https://img.shields.io/badge/Azure-Data%20Lakehouse-0078D4?logo=microsoftazure&logoColor=white)](#)
[![Databricks](https://img.shields.io/badge/Databricks-PySpark-FF3621?logo=databricks&logoColor=white)](#)
[![Delta Lake](https://img.shields.io/badge/Delta%20Lake-Bronze%2FSilver%2FGold-00ADD8)](#)
[![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811?logo=powerbi&logoColor=black)](#)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

> Pipeline end-to-end de un **Data Lakehouse** sobre Azure: ingesta desde SQL Server on-premises con Azure Data Factory hacia Azure Data Lake Storage Gen2, transformación en Azure Databricks (PySpark + Delta Lake) bajo arquitectura **Medallion**, gobernanza con Unity Catalog y consumo desde Power BI sobre dataset de **AdventureWorks**.

**Proyecto académico grupal** desarrollado como entregable final de la **Especialización Azure Data Engineer del DMC Institute** (Lima, 2026).

---

## Tabla de contenido

1. [Demo visual](#1-demo-visual)
2. [Problema de negocio](#2-problema-de-negocio)
3. [Arquitectura](#3-arquitectura)
4. [Stack tecnológico](#4-stack-tecnológico)
5. [Estructura del repositorio](#5-estructura-del-repositorio)
6. [Setup y prerrequisitos](#6-setup-y-prerrequisitos)
7. [Decisiones técnicas](#7-decisiones-técnicas)
8. [Resultados medibles](#8-resultados-medibles)
9. [Lecciones aprendidas](#9-lecciones-aprendidas)
10. [Equipo](#10-equipo)
11. [Enlaces y créditos](#11-enlaces-y-créditos)

---

## 1. Demo visual

Capturas del dashboard final en Power BI sobre el modelo dimensional Gold:

### Análisis general (KPIs ejecutivos)
![Análisis General](docs/screenshots/analisis-general.png)

### Análisis por clientes
![Análisis Clientes](docs/screenshots/analisis-clientes.png)

### Análisis por productos
![Análisis Productos](docs/screenshots/analisis-productos.png)

---

## 2. Problema de negocio

> **Nota sobre el cambio de scope (importante):** El **plan original** contemplaba usar dos datasets públicos de Kaggle (`marketing_campaign_dataset` + `synthetic_social_media_engagement`) para análisis de redes sociales y campañas de marketing. Durante el desarrollo, el equipo decidió **pivotar** a la base relacional **AdventureWorks2014** porque:
>
> 1. Los datasets de Kaggle eran archivos planos (CSV), no relacionales — no permitían demostrar bien la ingesta desde un OLTP con joins entre tablas.
> 2. AdventureWorks ofrece un modelo relacional completo (5 tablas con FKs entre Sales, Production, Person) ideal para mostrar el flujo end-to-end Bronze → Silver → Gold con joins reales.
> 3. Permite ejercitar el connector de SQL Server on-prem + Self-hosted Integration Runtime, que era requisito del curso.
>
> El pipeline real opera **exclusivamente sobre AdventureWorks**. Quedan en el repo solo evidencias históricas del plan original: `notebooks/_LEGACY_modelo_kaggle_abandonado.sql` y la nota inicial en [`docs/PLAN_PROYECTO.md`](docs/PLAN_PROYECTO.md).

Se requiere consolidar la información transaccional de un sistema OLTP de ventas (AdventureWorks) en un Data Lakehouse cloud que permita:

- **Centralizar** los datos crudos en un repositorio único versionado.
- **Estandarizar** los datos para análisis (limpieza, joins, deduplicación).
- **Modelar dimensionalmente** los datos para análisis ad-hoc en BI.
- **Servir** información a usuarios de negocio mediante un dashboard interactivo.
- **Cumplir** con principios de gobernanza (catalogación, control de acceso, lineaje).

El caso de uso simula una empresa que necesita análisis comerciales (ventas por producto, cliente, período) sin sobrecargar el sistema OLTP de origen.

---

## 3. Arquitectura

### Vista general (Mermaid)

```mermaid
flowchart LR
    classDef src fill:#FFE699,stroke:#000,color:#000
    classDef ingest fill:#BDD7EE,stroke:#000,color:#000
    classDef bronze fill:#C6E0B4,stroke:#000,color:#000
    classDef silver fill:#F4B084,stroke:#000,color:#000
    classDef gold fill:#FFD966,stroke:#000,color:#000
    classDef bi fill:#F2C811,stroke:#000,color:#000

    SRC["SQL Server on-prem<br/>AdventureWorks2014<br/>5 tablas"]:::src

    SHIR["Self-hosted<br/>Integration Runtime"]:::ingest
    ADF["Azure Data Factory<br/>Pipeline Raw"]:::ingest

    ADLS_RAW["ADLS Gen2<br/>raw/<br/>Parquet"]:::bronze
    ADLS_STG["ADLS Gen2<br/>staging/<br/>Delta"]:::silver
    ADLS_ANA["ADLS Gen2<br/>analytics/<br/>Delta"]:::gold

    DBX["Azure Databricks<br/>PySpark + Unity Catalog"]:::silver
    SQLW["Databricks<br/>SQL Warehouse"]:::gold

    PBI["Power BI<br/>Dashboard"]:::bi

    SRC --> SHIR --> ADF --> ADLS_RAW
    ADLS_RAW --> DBX
    DBX --> ADLS_STG
    ADLS_STG --> DBX
    DBX --> ADLS_ANA
    ADLS_ANA --> SQLW --> PBI

    linkStyle default stroke:#000,stroke-width:1.5px
```

### Capas del Lakehouse (Medallion)

| Capa | Sinónimo | Formato | Contenido |
|---|---|---|---|
| `raw/` | Bronze | Parquet | Copia exacta de las 5 tablas SQL Server (sin transformación) |
| `staging/` | Silver | Delta | Datos limpios, joins, tipos correctos, deduplicación |
| `analytics/` | Gold | Delta | Modelo dimensional Kimball (fact + dims) listo para BI |

### Modelo dimensional (estrella)

```mermaid
erDiagram
    fact_sales ||--o{ dim_product : "product_key"
    fact_sales ||--o{ dim_customer : "customer_key"
    fact_sales ||--o{ dim_date : "date_key"

    fact_sales {
        bigint sales_order_id PK
        bigint sales_order_detail_id PK
        bigint customer_key FK
        bigint product_key FK
        int date_key FK
        decimal quantity
        decimal unit_price
        decimal discount
        decimal line_total
    }
    dim_product {
        bigint product_key PK
        string product_number
        string product_name
        decimal list_price
        string color
        string size
    }
    dim_customer {
        bigint customer_key PK
        int customer_id
        int person_id
        string first_name
        string last_name
        string full_name
        boolean is_store
    }
    dim_date {
        int date_key PK
        date full_date
        int day
        int month
        int quarter
        int year
        string day_of_week
    }
```

---

## 4. Stack tecnológico

| Categoría | Tecnología | Versión / Detalle |
|---|---|---|
| **Cloud** | Microsoft Azure | Subscription gratuita |
| **Orquestación** | Azure Data Factory | Pipeline `Raw` con Copy Activity |
| **Connector on-prem** | Self-hosted Integration Runtime | Acceso al SQL Server local |
| **Storage** | Azure Data Lake Storage Gen2 | Container `adventureworks-datalake` con jerarquía |
| **Procesamiento** | Azure Databricks | Cluster PySpark + Notebooks |
| **Tabla format** | Delta Lake | ACID, time travel, schema evolution |
| **Gobernanza** | Unity Catalog | Catalog + 2 Schemas (staging, analytics) |
| **Modelado** | Star schema (Kimball) | 1 fact + 3 dimensions |
| **BI** | Power BI Desktop | Dashboard `.pbix` con 3 páginas |
| **Source DB** | SQL Server Express on-prem | AdventureWorks2014 (5 tablas) |

---

## 5. Estructura del repositorio

```text
ProyectoFinal-Azure-DataLake/
├── README.md                       ← este archivo
├── LICENSE                         ← MIT
├── .gitignore                      ← excluye .env, secrets, cache
├── .env.example                    ← plantilla de variables (sin valores reales)
│
├── docs/                           ← documentación + diagramas + screenshots
│   ├── CONTEXTO.md                 ← contexto técnico completo
│   ├── PLAN_PROYECTO.md            ← plan original del curso
│   ├── DIVISION_TRABAJO.md         ← distribución de tareas en el equipo
│   ├── GUIA_PASO_A_PASO.md         ← guía operativa (DDL → notebooks → PBI)
│   ├── ARQUITECTURA_DRAWIO.drawio  ← diagrama editable
│   ├── ARQUITECTURA_DRAWIO.html    ← diagrama renderizado
│   └── screenshots/
│       ├── analisis-general.png
│       ├── analisis-clientes.png
│       └── analisis-productos.png
│
├── notebooks/                      ← notebooks Databricks (PySpark + SQL)
│   ├── createTablas.ipynb          ← DDL completo de schemas y tablas (Bronze/Silver/Gold)
│   ├── _LEGACY_modelo_kaggle_abandonado.sql ← SQL del plan ORIGINAL (Kaggle, descartado)
│   ├── carga_stg_sales_order.ipynb ← Silver: join header+detail
│   ├── carga_stg_product.ipynb     ← Silver: limpieza Product
│   ├── carga_stg_customer.ipynb    ← Silver: join customer+person
│   ├── carga_dim_date.ipynb        ← Silver: dim_date generada
│   ├── carga_analytics.ipynb       ← Gold: fact + dims
│   ├── DIAGRAMA_NOTEBOOKS.html
│   ├── DIAGRAMA_PIPELINE_COMPLETO.html
│   ├── MODELO_DATOS.html
│   └── migracionAdventureWorks.dbc ← export Databricks (.dbc)
│
├── adf/                            ← exports Azure Data Factory (sanitizados)
│   ├── raw/                        ← pipeline Raw (manifest + JSON)
│   └── raw_support_live/           ← pipeline + datasets + linkedService
│       ├── pipeline/
│       ├── dataset/
│       └── linkedService/          ← (con credenciales <REDACTED>)
│
├── infra/                          ← Infrastructure-as-Code
│   └── arm_template/               ← ARM templates de ADF (sanitizados)
│       ├── ARMTemplateForFactory.json
│       ├── ARMTemplateParametersForFactory.json
│       └── linkedTemplates/
│
├── powerbi/
│   └── Dashboard Proyecto Final.pbix  ← reporte interactivo (3 páginas)
│
├── presentation/                   ← material de sustentación
│   ├── PRESENTACION.html
│   ├── GUION.md
│   ├── GUIA_ESTUDIO.md
│   └── PREGUNTAS_RESPUESTAS.md
│
└── pc1_northwind/                  ← BONUS: práctica calificada previa
    └── README.md                   ← (mini-proyecto Northwind → Lake)
```

---

## 6. Setup y prerrequisitos

### Requisitos

- Suscripción Azure activa
- Azure CLI o portal web
- Acceso a SQL Server on-prem con AdventureWorks2014 (puede ser SQL Server Express local)
- Power BI Desktop (para abrir el `.pbix`)
- Databricks workspace en Azure

### Reproducir el proyecto

1. **Clonar el repo y configurar credenciales**
   ```bash
   git clone https://github.com/<usuario>/ProyectoFinal-Azure-DataLake.git
   cd ProyectoFinal-Azure-DataLake
   cp .env.example .env
   # Editar .env con tus valores reales (NO commitear)
   ```

2. **Desplegar la infraestructura (Azure)**
   - Crear Resource Group
   - Desplegar ADF, ADLS Gen2, Databricks workspace, Access Connector
   - Importar `infra/arm_template/ARMTemplateForFactory.json` en ADF (reemplazando parámetros con tus valores)

3. **Configurar Self-hosted Integration Runtime**
   - Instalar el agente IR en la máquina con SQL Server local
   - Registrar con la auth key de ADF
   - El linkedService `SqlServerOrigen` apuntará a este IR

4. **Cargar datos a Bronze (raw)**
   - Disparar el pipeline `Raw` en ADF (copia las 5 tablas a `raw/` en Parquet)

5. **Procesar Silver y Gold (Databricks)**
   - Importar `notebooks/migracionAdventureWorks.dbc` al workspace
   - Ejecutar en orden:
     1. `createTablas.ipynb`
     2. `carga_stg_sales_order.ipynb`
     3. `carga_stg_product.ipynb`
     4. `carga_stg_customer.ipynb`
     5. `carga_dim_date.ipynb`
     6. `carga_analytics.ipynb`

6. **Conectar Power BI**
   - Crear SQL Warehouse en Databricks
   - Abrir `powerbi/Dashboard Proyecto Final.pbix`
   - Reemplazar conexión a tu workspace Databricks (Partner Connect u ODBC)

---

## 7. Decisiones técnicas

| Decisión | Justificación |
|---|---|
| **Parquet en raw/** | Formato columnar eficiente, conserva schema, alto compression ratio |
| **Delta Lake en staging/ y analytics/** | ACID transactions, time travel, schema evolution, merge schema |
| **DECIMAL en montos monetarios** | Evita errores de redondeo inherentes a DOUBLE en operaciones financieras |
| **LEFT JOIN en customer + person** | Preserva clientes tipo "tienda" (sin PersonID) que de otro modo se perderían |
| **INNER JOIN en sales_order header + detail** | Solo interesan órdenes con detalle de productos |
| **LOCATION explícito en Delta tables** | Control sobre ubicación física de los datos en ADLS |
| **Convención `_id` en staging vs `_key` en analytics** | Convención Kimball para distinguir IDs naturales de surrogate keys |
| **Unity Catalog con schemas separados** | Aislamiento entre staging y analytics, control de permisos granular |
| **Self-hosted IR** | Necesario para acceder al SQL Server on-prem desde ADF cloud |

---

## 8. Resultados medibles

- **5 tablas** del OLTP (AdventureWorks) ingestadas a Bronze
- **3 tablas Silver** producidas (joins + limpieza)
- **4 tablas Gold** (1 fact + 3 dims) en modelo estrella
- **1 dashboard Power BI** con 3 páginas (general, clientes, productos)
- **Unity Catalog** con 2 schemas (staging_AdventureWorks, analytics_AdventureWorks)
- **Pipeline ADF reproducible** vía ARM template

---

## 9. Lecciones aprendidas

Documentadas en detalle en [`docs/`](docs/) y [`presentation/LECCIONES_APRENDIDAS.md`](presentation/LECCIONES_APRENDIDAS.md). Highlights:

- **Cross Join en ADF Data Flow no existe**: workaround con dummy `join_key = 1` + Inner Join.
- **`daysBetween()` no existe en Data Flow**: usar `toInteger(divide(toLong(d1) - toLong(d2), 86400000))`.
- **`${formatDateTime()}` es Pipeline syntax, NO Data Flow**: usar `concat()` + `toString()` en Data Flow expressions.
- **Self-hosted IR es necesario** para acceso a SQL Server local desde ADF cloud.
- **Unity Catalog requiere Access Connector** correctamente configurado con permisos sobre el storage.
- **Apagar el cluster Databricks** y recursos después de cada sesión es crítico para no quemar los créditos gratis.

---

## 10. Equipo

Proyecto académico grupal de 3 integrantes:

- **Edgardo Solís** — Notebooks de staging (`stg_product`, `stg_customer`, `dim_date`), modelo Gold y conexión Power BI
- **Alexander Loza** — Infraestructura inicial, ADF pipelines, primer notebook (`stg_sales_order`)
- **Ángel Castro** — Documentación, presentación, análisis exploratorio

> Aporte propio del autor de este repositorio (Edgardo Solís) detallado en commit history y `docs/DIVISION_TRABAJO.md`.

---

## 11. Enlaces y créditos

- **Especialización**: [DMC Institute — Azure Data Engineer Specialization](https://www.dmcperu.com)
- **Dataset**: [AdventureWorks 2014 — Microsoft sample database](https://learn.microsoft.com/en-us/sql/samples/adventureworks-install-configure)
- **Documentación oficial**:
  - [Azure Data Factory](https://learn.microsoft.com/en-us/azure/data-factory/)
  - [Azure Databricks](https://learn.microsoft.com/en-us/azure/databricks/)
  - [Delta Lake](https://docs.delta.io/)
  - [Unity Catalog](https://learn.microsoft.com/en-us/azure/databricks/data-governance/unity-catalog/)

---

## Aviso de seguridad y privacidad

- **Todos los datos sensibles** (subscription IDs, hostnames de origen, encrypted credentials) **fueron sanitizados** antes de hacer público el repositorio.
- Los archivos `.env` y secrets están excluidos vía `.gitignore`.
- La cuenta Azure utilizada durante el desarrollo era una suscripción gratuita de prueba **ya finalizada**; los recursos no existen actualmente.
- Para reproducir el proyecto, se requiere configurar credenciales propias (ver `.env.example`).

---

**Licencia:** MIT — ver [LICENSE](LICENSE).
