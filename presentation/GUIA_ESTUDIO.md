# Guia de Estudio Personal - Antes de la Presentacion

> Propuesta de que leer y en que orden para llegar preparado. Aprox 2-3 horas de estudio.

---

## Bloque 1: Contexto general (30 min)

**Objetivo:** entender el proyecto a alto nivel.

### Leer en orden:
1. **`01_Documentacion/CONTEXTO.md`** (10 min)
   - Este es el documento base. Leerlo entero.
   - Enfocarse en: que construimos, arquitectura, las 3 capas.

2. **`ARQUITECTURA_DRAWIO.html`** abierto en navegador (5 min)
   - Mirar el flujo: SQL → ADF → Lake → Databricks → PowerBI
   - Identificar cada componente en el diagrama

3. **`CONTEXTO.md` seccion 9 (Decisiones tecnicas)** (15 min)
   - Memorizar las 7 decisiones tecnicas
   - Si entiendes el *porque* de cada una, puedes defender el proyecto

**Al terminar este bloque debes poder explicar:**
- El caso de uso en 1 oracion
- El flujo de datos en 3-4 oraciones
- Las 3 capas medallion y que hay en cada una

---

## Bloque 2: Conceptos tecnicos (45 min)

**Objetivo:** dominar la terminologia que usa el profe.

### Leer:
1. **`PREGUNTAS_RESPUESTAS.md`** completo (30 min)
   - Leer preguntas y respuestas 2 veces
   - Marcar las que te cuesta recordar para volver despues

2. **Glosario del `CONTEXTO.md` seccion 12** (5 min)
   - Memorizar siglas: RDV, UDV, DDV, ADLS, Delta, Unity Catalog

3. **Repaso activo** (10 min)
   - Cerrar todo y tratar de explicar en voz alta:
     - Que es Delta y por que es mejor que Parquet
     - Que es Unity Catalog
     - Diferencia entre RAW, Staging y Analytics
     - Que hace el SQL Warehouse

**Al terminar este bloque debes poder responder sin leer:**
- RDV/UDV/DDV
- Para que sirve cada capa
- Por que Databricks y no ADF Data Flows
- Por que DECIMAL y no DOUBLE

---

## Bloque 3: Notebooks y codigo (45 min)

**Objetivo:** poder explicar cualquier notebook si el profe pide abrirlo.

### Abrir uno por uno y entender:

1. **`05_Databricks_Notebooks/createTablas.ipynb`** (10 min)
   - Que hace: crea schemas + DDL de todas las tablas
   - Conceptos: USING DELTA, LOCATION, IF NOT EXISTS

2. **`05_Databricks_Notebooks/carga_stg_sales_order.ipynb`** (10 min)
   - Que hace: JOIN header + detail
   - Conceptos: `spark.read.parquet`, alias, inner join, cast, saveAsTable

3. **`05_Databricks_Notebooks/carga_stg_customer.ipynb`** (10 min)
   - Que hace: LEFT JOIN customer + person, concat full_name
   - Conceptos: left join, coalesce, concat_ws, when/otherwise

4. **`05_Databricks_Notebooks/carga_stg_product.ipynb`** (5 min)
   - Que hace: limpieza de nulos
   - Conceptos: when isNull, reemplazo de valores

5. **`05_Databricks_Notebooks/carga_dim_date.ipynb`** (5 min)
   - Que hace: genera dimension de fechas con sequence()
   - Conceptos: min/max de una columna, sequence, date_format YYYYMMDD

6. **`05_Databricks_Notebooks/carga_analytics.ipynb`** (5 min)
   - Que hace: construye fact_sales + dim_product + dim_customer
   - Conceptos: renombrado _id a _key, creacion de date_key

**Al terminar este bloque debes poder:**
- Explicar que hace cada celda de cualquier notebook
- Responder si preguntan "por que este JOIN es LEFT y no INNER"
- Defender el uso de `mergeSchema=true`

---

## Bloque 4: Presentacion y guion (30 min)

**Objetivo:** saber que decir y en que slide.

### Hacer:
1. **Abrir `07_Presentacion/PRESENTACION.html`** (5 min)
   - Recorrerla entera con las flechas del teclado
   - Familiarizarse con el diseno

2. **Leer `07_Presentacion/GUION.md`** (15 min)
   - Leer slide por slide el texto sugerido
   - Identificar los "puntos clave" de cada uno

3. **Ensayo en voz alta** (10 min)
   - Poner la presentacion en pantalla
   - Leer el guion mirando cada slide
   - Si ves una slide y no sabes que decir, volver al guion

**Al terminar este bloque debes:**
- Conocer la estructura de las 12 slides
- Tener claras las 3-4 oraciones clave de cada slide

---

## Bloque 5: Preguntas y respuestas (30 min)

**Objetivo:** estar listo para lo que pregunte el profe.

### Hacer:
1. **Releer `PREGUNTAS_RESPUESTAS.md`** (15 min)
   - Ahora con mas contexto, memorizar las respuestas clave
   - Enfocarse en la seccion 11 (preguntas tramposas)

2. **Autoevaluacion** (15 min)
   - Cerrar todos los documentos
   - Tratar de responder 10 preguntas al azar en voz alta
   - Si no puedes, volver al MD y releer

**Preguntas a las que DEBES saber responder:**
- ¿Cual es el caso de uso?
- ¿Por que AdventureWorks?
- ¿Que es medallion?
- ¿Que es Delta y por que mejor que Parquet?
- ¿Por que separar staging de analytics?
- ¿Como se conecta PowerBI a Databricks?
- ¿Como escalaria si los datos crecen?
- ¿Que harian diferente?

---

## Priorizacion si tienes poco tiempo (solo 1 hora)

Si solo tienes 1 hora, haz esto:

1. **15 min:** `CONTEXTO.md` entero
2. **20 min:** `PREGUNTAS_RESPUESTAS.md` seccion 1, 2, 5, 6 (arquitectura, medallion, databricks, modelo)
3. **15 min:** `GUION.md` slide por slide
4. **10 min:** Ensayo en voz alta

---

## Noche antes de presentar

- **NO** intentar aprender cosas nuevas, solo repasar
- Dormir bien (6-8 horas minimo)
- Tener preparado mentalmente:
  - Que vas a decir en tu primer slide asignado
  - Que hacer si el profe interrumpe (responder corto y seguir)
  - Que hacer si no sabes algo (pasar la pregunta al compañero)

---

## Dia de la presentacion

### 2 horas antes:
- Prender compute de Databricks (tarda 5-7 min pero asi esta listo)
- Prender SQL Warehouse si van a mostrar PowerBI
- Abrir en pestanas del navegador:
  1. Azure Portal (mostrar Resource Group)
  2. Databricks workspace
  3. PowerBI con el dashboard
  4. PRESENTACION.html

### 30 min antes:
- Repasar el guion rapido
- Repasar preguntas/respuestas seccion 11 (tramposas)

### Durante la presentacion:
- Hablar despacio
- Mirar al profe, no a la pantalla
- Si no sabes algo, pasar la pregunta
- Confiar en el equipo

---

## Tu checklist personal

Marca lo que ya cumples:

- [ ] Se el caso de uso en 1 oracion
- [ ] Puedo explicar RDV/UDV/DDV
- [ ] Entiendo por que Parquet en raw y Delta en las otras capas
- [ ] Conozco las 5 tablas origen de AdventureWorks
- [ ] Se explicar el modelo estrella (fact + 3 dims)
- [ ] Puedo defender el INNER JOIN en sales_order y el LEFT JOIN en customer
- [ ] Se que es Unity Catalog y su estructura (catalogo → schema → tabla)
- [ ] Se para que sirve el SQL Warehouse
- [ ] Puedo responder "¿Por que DECIMAL y no DOUBLE?"
- [ ] Lei el guion y se que decir en mis slides asignadas
- [ ] Revise el banco de preguntas dificiles al menos 2 veces

Si no marcas al menos 8 de 11, repasar las que faltan antes de presentar.
