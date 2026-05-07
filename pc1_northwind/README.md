# PC1 — Migración Northwind a Data Lake

> Práctica calificada previa al proyecto final de la **Especialización Azure Data Engineer (DMC)**, marzo 2026.

Mini-proyecto end-to-end equivalente al proyecto final pero a menor escala, usando el dataset clásico **Northwind** de SQL Server.

---

## Objetivo

Migrar la BD relacional **Northwind** (SQL Server local) a un **Azure Data Lake Storage Gen2** vía **Azure Data Factory**, aplicando transformaciones con **Data Flows** sobre 3 entidades clave (Customers, Orders, OrderDetails).

---

## Arquitectura

```mermaid
flowchart LR
    classDef src fill:#FFE699,stroke:#000,color:#000
    classDef adf fill:#BDD7EE,stroke:#000,color:#000
    classDef lake fill:#C6E0B4,stroke:#000,color:#000

    SRC["SQL Server local<br/>Northwind"]:::src
    ADF["Azure Data Factory<br/>Pipeline + Data Flows"]:::adf
    LAKE["ADLS Gen2<br/>raw/ + transformed/"]:::lake

    SRC --> ADF --> LAKE

    linkStyle default stroke:#000,stroke-width:1.5px
```

---

## Componentes entregados

| Archivo / Carpeta | Descripción |
|---|---|
| `ARQUITECTURA_DATOS.pdf` | Diagrama de arquitectura presentado para evaluación |
| `ARQUITECTURA_DATOS.md` | Versión markdown del diagrama (editable) |
| `ARQUITECTURA_DATOS.html` | Versión renderizada del diagrama |
| `GUIA_COMPLETA_PC1.md` | Guía paso a paso del proyecto completo (38 KB de documentación) |
| `EvidenciaPipeline.png` | Captura del pipeline ejecutado en Azure |
| `Northwind_schema.sql` | Script SQL para crear la BD Northwind localmente |
| `arm_template/` | Export ARM template de la Data Factory (sanitizado) |
| `pipeline/` | Definición JSON del pipeline de migración |
| `pipeline_support/` | Pipeline + datasets + linked services soporte (sanitizados) |
| `df_customers/` | Data Flow para transformación de Customers |
| `df_orderdetails/` | Data Flow para transformación de OrderDetails |
| `df_orders/` | Data Flow para transformación de Orders |

---

## Stack utilizado

- SQL Server Express (local) — origen
- Azure Data Factory — orquestación y transformación
- Self-hosted Integration Runtime — bridge a SQL Server local
- ADLS Gen2 — destino (formato Parquet)
- Data Flows visuales en ADF — transformaciones (filtros, derived columns, joins)

---

## Aviso

Los exports JSON de ADF en los `.zip` fueron sanitizados de credenciales y hostnames específicos. Para reproducir, configurar variables propias.

Este sub-proyecto se incluye como **evidencia complementaria** del trayecto formativo en la especialización.
