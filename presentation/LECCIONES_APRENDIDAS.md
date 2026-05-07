# Lecciones Aprendidas

## Tecnicas

**Arquitectura por capas.** Separar los datos en raw, staging y analytics hace el pipeline mas mantenible. Si algo falla en analytics, no tocamos staging ni raw. Ademas cada capa se puede reconstruir desde la anterior sin perder informacion.

**Delta Lake sobre Parquet.** En las capas donde los datos se actualizan (staging y analytics), Delta aporta transacciones ACID, time travel y evolucion de schema. En raw mantuvimos Parquet porque el archivo no cambia una vez copiado desde el origen.

**Cada herramienta en lo que hace mejor.** ADF es muy bueno para ingesta y orquestacion, pero las transformaciones complejas se hacen mejor en Databricks con PySpark. Intentar hacer todo en Data Flows de ADF nos habria limitado (en un taller previo tuvimos problemas con funciones faltantes y sintaxis entre Pipeline y Data Flow).

**Tipos de datos importan.** Cambiar money de SQL Server a DECIMAL y no DOUBLE evito errores de redondeo en montos. Esto es critico cuando sumamos 31 mil transacciones.

**Unity Catalog simplifica la gobernanza.** Organizar las tablas en catalogo → schema → tabla con nombres claros (staging_AdventureWorks, analytics_AdventureWorks) hace el proyecto facil de navegar.

## Operativas

**El compute consume creditos todo el tiempo que este prendido.** Configurar auto-stop de 30 minutos y apagar el cluster cuando no se trabaja es fundamental en un proyecto de estudio. La primera semana lo dejamos prendido y gastamos mas creditos de lo previsto.

**Trabajar con notebooks modulares.** Tener seis notebooks pequenos en lugar de uno enorme permitio que el equipo trabajara en paralelo y que al fallar un paso no tuvieramos que reejecutar todo desde cero.

**Probar cada capa antes de pasar a la siguiente.** Despues de cargar staging hicimos queries de validacion (conteos, nulos) antes de empezar analytics. Si un JOIN estaba mal, lo detectabamos temprano.

## De coordinacion de equipo

**Documentar decisiones tempranas.** Acordar desde el inicio que usariamos _id en staging y _key en analytics nos ahorro inconsistencias cuando cada uno hizo su notebook.

**Compartir el Resource Group.** Dar acceso a los tres integrantes desde el principio evito que uno fuera el unico cuello de botella.

## Lo que hariamos diferente

- **Automatizar la ejecucion con Airflow.** Actualmente los notebooks se ejecutan manualmente en orden. Con un DAG en Airflow podriamos orquestar todo el pipeline, definir dependencias entre tareas y programar ejecuciones diarias.
- **Carga incremental.** Usar la columna ModifiedDate de AdventureWorks con watermarks para no reprocesar todo cada vez. Lo vimos en un taller previo pero no lo implementamos aqui por tiempo.
- **Versionamiento en Git.** Ya mantenemos los notebooks en un repositorio, pero falta integrar el workspace de Databricks directamente con el repo para sincronizacion automatica de cambios.
