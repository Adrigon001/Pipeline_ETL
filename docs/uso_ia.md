# Registro de uso de IA · Entregas 1 y 2 ETL

Este registro resume cómo se usó la IA en las dos entregas. La segunda está al final.

## Herramientas

- **Claude (Anthropic)**, dentro de un Proyecto con el enunciado, la plantilla de la memoria y los materiales de la asignatura como contexto.

## Adrián González Marín · precios de carburantes, utilidades comunes, métricas y memoria

| Fase | Para qué se usó la IA | Qué se revisó o cambió |
| --- | --- | --- |
| Extracción (01a) | Le pedí que me explicara reintentos, backoff, idempotencia y fallback y que me propusiera el código por bloques | Ejecuté cada bloque primero con 3 días. Comprobé la idempotencia (al repetir: «Ya estaban: 3» y el mismo número de filas) y el plan B (2.670 filas). Decidí guardar el JSON por día antes de cargar la tabla |
| Perfilado (02a) | Me ayudó a crear funciones reutilizables de perfilado (`utils_calidad`) y comprobaciones concretas | Un recuento aproximado sugería un falso problema en los municipios y lo descarté con recuentos exactos. Corregí un filtro de rótulos que marcaba marcas reales (BP, Q8) |
| Silver (03a) | Le pedí un catálogo de reglas, el código de cada regla y ayuda para diagnosticar errores | Elegí las reglas junto con Igor: añadimos R16 y R17 y descartamos una regla de atípicos por provincia. Amplié R08 tras ver variantes reales (`SIN ROTULO`, `(SIN RÓTULO)`). Debatí R14 y la mantuve como marca, no como borrado. Corregí un error de sintaxis en los comentarios SQL (comillas) |
| Métricas (04) | Me ayudó con las funciones de métricas, el criterio antes/después y el índice de calidad | Acordé con Igor medir el dato crudo sin interpretar y usar la misma definición antes y después. Separé la validez de formato de la de contenido al detectar que la primera versión interpretaba la coma decimal. Resultado: índice 72,95 % → 100 % |
| Memoria y documentación | Le pedí borradores de mis secciones de la memoria, del README y de este registro | Revisé los textos y contrasté todas las cifras con las salidas reales de los notebooks |

## Igor Mariné Ivanova · Brent y tipo de cambio

| Fase | Para qué se usó la IA | Qué se revisó o cambió |
| --- | --- | --- |
| Organización del trabajo | Le planteé el plan de trabajo del grupo y le pedí ayuda para ordenarlo en pasos y resolver dudas de Git (ramas, merge, pull requests) | Organicé mi parte de principio a fin: una rama por tarea, un commit por cada bloque que funcionaba y un pull request por notebook, revisado por Adrián. Acordé con Adrián las convenciones comunes (`fallback/`, `_origen`, IDs RB, `utils_calidad`) y cómo trabajar en el notebook 04 sin pisarnos |
| Extracción (01b) | Le indiqué qué tenía que hacer cada celda (descargar las dos fuentes con reintentos, backoff y plan B, y cargarlas a bronze) y me ayudó a elaborar el código y a entender cada concepto | Ejecuté y comprobé cada celda en Databricks: la idempotencia (`ya_estaba`, 9.137 y 70 filas tras dos ejecuciones), la forma real del JSON de Frankfurter antes de aplanarlo y el plan B con una fuente caída. Decidí pedir el tipo de cambio desde el 24-abr por el festivo del 1-may y mantener la prueba del plan B como evidencia |
| Perfilado (02b) | Le indiqué qué comprobaciones necesitaba (días sin dato, duplicados, rangos, formatos y cruce entre fuentes) y me ayudó a elaborar el código con las funciones de `utils_calidad` | Ejecuté e interpreté cada resultado. El recuento aproximado (9.173) no cuadraba con las filas y lo verifiqué con un recuento exacto (9.137). Identifiqué los decimales variables, los días sin dato (28 y 27 de 92) y los 3 días sin pareja entre fuentes, y redacté el resumen por dimensión |
| Silver (03b) | Le indiqué qué reglas necesitaba silver (tipos, periodo, cuarentena, deduplicación, relleno de días, Brent en euros, atípicos) y me ayudó a elaborar su código, las restricciones y los comentarios | Apliqué y comprobé cada regla con su `assert`: 92 filas sin huecos, válidas + cuarentena = entrada, y rechazo de un precio negativo y de una fecha nula. Verifiqué a mano la conversión a euros (118,26 $ / 1,1702 = 101,06 €/barril) y decidí marcar los saltos de más del 8 % en vez de corregirlos |
| Métricas (04, sección 2) | Le indiqué qué métricas calcular y con qué criterio, y me ayudó a elaborar el código con las funciones comunes | Acordé con Adrián el criterio (dato crudo, misma definición antes y después, solo el periodo). Comprobé que ninguna métrica empeora y que las críticas quedan al 100 %. Resultado: índice 92,83 % → 100 % |
| Memoria y estudio | Le pedí un primer borrador de mi parte de la memoria a partir de mis resultados, y una guía de estudio para la defensa oral | Revisé el texto y contrasté todas las cifras con las salidas reales de mis notebooks. Usé la guía para poder explicar cada línea de código y cada decisión |

## Lo que no se hizo con IA

- No se inventaron datos, métricas ni resultados: todas las cifras de la memoria salen de las ejecuciones del repositorio.
- Las decisiones de alcance (periodo, productos, reparto, reglas que entran y que no) las tomó el grupo.

---

# Entrega 2 · Modelo dimensional, carga incremental y Job

## Herramientas

- **Claude (Anthropic)**, en el mismo Proyecto que la primera entrega, con el enunciado de la segunda, la plantilla y los materiales de las sesiones 5 y 6 como contexto.

## Cómo trabajamos con la IA en la entrega 2

- **Las decisiones las toma el grupo.** Cuando había varias opciones, le pedimos que parara y nos las planteara con sus consecuencias (D1–D22 en la memoria). Ejemplos: la dimensión junk (D6), silver por lote (D11) o si los horarios «L: …» crean versión (D12, que cambiamos tras revisar los datos).
- **Código sencillo y sin comentarios.** Una idea por celda; las explicaciones las recogimos aparte para poder defender cada línea.
- **Una celda cada vez.** Ejecutamos cada celda en Databricks antes de pasar a la siguiente y comprobamos su salida.

## Adrián González Marín · lotes, dim_gasolinera, fact_precios, preguntas 3 y 4, Job y documentación

| Fase | Para qué se usó la IA | Qué se revisó o cambió |
| --- | --- | --- |
| Lote de agosto y API bloqueada | Le pedí ayuda para entender por qué la API del Ministerio fallaba desde Databricks (`ConnectTimeout`) y para preparar un script de descarga desde mi ordenador | Comprobé que la API respondía desde el navegador y no desde Databricks. Ejecuté el script, conté los ficheros (31 días) y los subí al volumen. Elegimos ampliar el plan B con una muestra de Madrid de mayo y agosto (D15) |
| 01a y 03a por lotes (D11, D13) | Me propuso filtrar silver por las fechas del lote y que el plan B decidiera según los ficheros que hay en el volumen | Comprobé que, con mayo–julio, silver salía idéntica a la primera entrega (2.036.885 precios) y que con agosto quedaban 686.475 |
| dim_gasolinera SCD2 (06) | Le pedí que me explicara la SCD2 con un ejemplo cotidiano y que me propusiera el MERGE paso a paso (cerrar, insertar, SCD1) | Antes de cargar conté los cambios reales entre julio y agosto (37 gasolineras). Revisé la decisión de los horarios (D12) al ver que 496 gasolineras ya usaban ese formato en julio. Comprobé que la segunda ejecución no cambiaba nada. Detectamos que los widgets recordaban fechas antiguas y añadimos una comprobación que para el notebook |
| fact_precios (07) | Me ayudó con la dimensión junk, el enlace con la versión vigente, el MERGE con `hash_fila` y el liquid clustering | Verifiqué los recuentos de cada carga (2.036.885 + 686.475, 430 actualizadas tras D12) y el `DESCRIBE HISTORY` con la repetición del lote a 0 |
| Preguntas 3 y 4 (11) | Le pedí las consultas SQL y una primera interpretación | Comprobé que el filtro de venta pública y saltos casi no cambiaba el resultado. Revisé las interpretaciones contra las cifras de la salida |
| Job | Me guió en la creación del Job, sus parámetros y la exportación del JSON | Lancé el Job con agosto (correcto en 4 min 17 s) y quité del JSON exportado la ruta y el correo personales |
| Documentación | Le pedí borradores del README, del diagrama de arquitectura, de la memoria y de este registro | Revisé los textos y contrasté todas las cifras con las salidas reales de los notebooks |

## Igor Mariné Ivanova · dim_fecha, dim_producto, fact_brent_diario, calidad de gold, consumo y preguntas 1, 2 y 5

| Fase | Para qué se usó la IA | Qué se revisó o cambió |
| --- | --- | --- |
| 03b por lotes | Claude generó el cambio de `N_DIAS` para que silver del Brent y del tipo de cambio se quedara con el lote | Lo ejecuté celda a celda y comprobé que silver tenía los días del lote (92 en mayo–julio, 31 en agosto) |
| dim_fecha y dim_producto (05) | Claude generó el código | Lo ejecuté celda a celda y comprobé cada salida: 275 días sin claves repetidas, 3 productos con la fila −1 y ninguna clave de `fact_precios` sin su fecha o su producto. Elegí qué festivos marcar (D17: los 7 nacionales comunes) |
| fact_brent_diario (08) | Claude generó el código del `MERGE` por fecha | Comprobé el grano (123 fechas en 123 filas, sin nulos) y que repetir el lote no cambiaba nada |
| Calidad de gold (09) | Claude generó las comprobaciones (grano, claves, SCD2, huérfanas, sumas de control) | Ejecuté cada comprobación y revisé que todas pasaban con el lote de agosto |
| Consumo (10) | Claude me planteó las opciones del agregado con sus consecuencias y una recomendación | Decidí qué precios entran (D19) y cómo se carga (D20); en la D20 elegí una opción distinta de la que me recomendaba. Comprobé que la segunda pasada del lote no cambiaba nada |
| Preguntas 1, 2 y 5 (11) | Claude generó las consultas SQL y me planteó la ventana de la P1 | Elegí la ventana de 14 días (D22). Redacté las interpretaciones a partir de los resultados con los datos completos y revisé que cada afirmación cuadrara con las tablas; Claude ajustó la extensión a la que pide el enunciado |
| Dudas, errores y Git | Entender conceptos (SCD2, `MERGE`, idempotencia, funciones de ventana) y diagnosticar problemas: `dim_gasolinera` cargada con las fechas de agosto en mi espacio, los parámetros de los notebooks y un conflicto de Git | Las decisiones las tomé yo (D17 a D22) a partir de las opciones que me planteaba |

## Lo que no se hizo con IA

- No se inventaron datos, métricas ni resultados: todas las cifras de la memoria salen de las ejecuciones del repositorio.
- Las decisiones de diseño del modelo y del alcance las tomó el grupo.
