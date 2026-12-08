# Registro de uso de IA · Trabajo 1 ETL

Este registro resume cómo se usó la IA en este trabajo.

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
