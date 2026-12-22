# Pipeline ETL · Precios de los carburantes frente al Brent

Trabajos en grupo 1 y 2 de **Extracción, Transformación y Carga (ETL)** · Máster en Ciencia de Datos e IA · CUNEF Universidad · 2026-27
Grupo: **Adrián González Marín** · **Igor Mariné Ivanova**

Pipeline en Databricks con arquitectura medallion sobre el precio diario de los carburantes en España y el precio del petróleo:

- **Trabajo 1:** extracción a **bronze**, perfilado, limpieza y calidad en **silver**.
- **Trabajo 2:** modelo dimensional en **gold** (esquema en estrella con una dimensión SCD2), carga incremental con `MERGE` idempotente, orquestación con un Job y preguntas de negocio en SQL.

Periodo: **carga inicial del 1 de mayo al 31 de julio de 2026** (92 días) y **lote incremental del 1 al 31 de agosto de 2026** (31 días).

## Preguntas de negocio

1. ¿Se trasladan las subidas del Brent al surtidor más rápido que las bajadas, y con cuántos días de retraso?
2. ¿Cómo evoluciona el diferencial entre el precio en surtidor y el Brent, en €/litro, en gasolina y gasóleo?
3. ¿Qué diferencia de precio hay entre grandes petroleras, low cost, hipermercados e independientes?
4. ¿Cuánto puede ahorrar un conductor eligiendo la gasolinera más barata de su municipio (municipios con 5 o más gasolineras)?
5. ¿Existe un «efecto lunes» en los precios?

Las consultas SQL, sus resultados y su interpretación están en `notebooks_pipeline/11_preguntas_negocio`.

## Fuentes y licencias

| Fuente | Formato | Acceso | Licencia |
| --- | --- | --- | --- |
| Precios por gasolinera y día (Ministerio para la Transición Ecológica) | API REST, JSON | `https://energia.serviciosmin.gob.es/ServiciosRestCarburantes/PreciosCarburantes` (`EstacionesTerrestresHist/{DD-MM-AAAA}`) | Reutilización de la información del sector público, citando la fuente |
| Brent diario en USD (EIA, vía datasets/oil-prices) | CSV | `https://raw.githubusercontent.com/datasets/oil-prices/main/data/brent-daily.csv` | ODC-PDDL-1.0 (dominio público) |
| Tipo de cambio EUR/USD (BCE, vía Frankfurter) | API REST, JSON | `https://api.frankfurter.dev/v1/{inicio}..{fin}?base=EUR&symbols=USD` | API con licencia MIT; tipos públicos del BCE |

La clave de cruce entre las tres fuentes es la **fecha**. Dentro de los precios: `id_eess` (gasolinera), `id_municipio` e `id_provincia`.

### Aviso: la API del Ministerio no responde desde Databricks

Desde diciembre de 2026 la API del Ministerio rechaza las conexiones que llegan desde Databricks (`ConnectTimeout`), aunque responde con normalidad desde un ordenador personal. El pipeline está preparado para las dos situaciones:

- **Sin intervención (plan B automático).** Si el volumen no tiene ningún JSON de precios, `01a` usa la muestra de `fallback/carburantes/`: gasolineras de Madrid del 1 al 3 de mayo (carga inicial) y del 1 al 3 de agosto (lote). Con ella el pipeline completo se ejecuta de principio a fin, incluido el `MERGE` del lote.
- **Con los datos completos.** Descargar los días desde un ordenador con el script `herramientas/descargar_carburantes.ps1` (PowerShell, incluido en Windows) y subirlos al volumen `/Volumes/workspace/etl_carburantes/raw/carburantes/` (*Catalog → Volumes → Upload*). `01a` detecta que los ficheros ya están y no llama a la API.

```powershell
powershell -ExecutionPolicy Bypass -File herramientas\descargar_carburantes.ps1 -Desde 2026-05-01 -Hasta 2026-08-31
```

El script usa la misma URL, cabeceras y validación que `01a` y guarda cada día como `precios_AAAA-MM-DD.json`, el nombre que espera el pipeline.

## Requisitos

- Databricks Free Edition (cómputo serverless). Catálogo `workspace`; el esquema `etl_carburantes` y el volumen `raw` los crea `00_config`.
- Ninguna clave de API: las tres fuentes son abiertas.

## Arquitectura

```
Fuentes ──► bronze ──────────► silver ──────────────► gold ────────────────► consumo
(API, CSV)  (tal cual llega,   (limpio y tipado;      (estrella; acumula     (preguntas SQL,
            todo el volumen)    solo el lote actual)   el histórico)          vista agregada)
```

- **Silver contiene el lote en curso** (filtra por `fecha_inicio` y `fecha_fin`); **gold acumula** todos los lotes con `MERGE`.
- El mismo código produce la carga inicial o el lote incremental: solo cambian las fechas.
- Diagrama completo: `docs/img/arquitectura.png` **[pendiente]**.

## Modelo dimensional (gold)

Proceso de negocio: publicación diaria del precio de cada carburante en cada gasolinera.

| Tabla | Tipo | Grano / clave | Carga | Filas (tras el lote de agosto) |
| --- | --- | --- | --- | --- |
| `fact_precios` | Hechos | Una fila por gasolinera, día y producto | `MERGE` por (`id_eess`, `fecha`, `producto`) con `hash_fila`; liquid clustering por (`sk_fecha`, `sk_gasolinera`) | 2.723.360 |
| `dim_gasolinera` | Dimensión SCD2 | Una fila por versión de gasolinera (`sk_gasolinera = xxhash64(id_eess, valido_desde)`) | Carga inicial + `MERGE` SCD2 (cerrar e insertar) + SCD1 | 11.713 (11.676 vigentes, 37 cerradas) |
| `dim_marcas_calidad` | Dimensión junk | Una fila por combinación de marcas de calidad (8 + fila −1) | Generada | 9 |
| `dim_fecha` | Dimensión | Un día (`sk_fecha` = yyyyMMdd), con día de la semana, fin de semana y 7 festivos nacionales comunes | Generada con `sequence` + `explode` (1-abr a 31-dic de 2026) | 275 |
| `dim_producto` | Dimensión | Un producto (`sk_producto = xxhash64(producto)`) | Generada a partir de silver | 3 (2 productos + fila −1) |
| `fact_brent_diario` | Hechos | Un día: Brent en USD/barril y €/litro y tipo de cambio | `MERGE` por fecha | 123 |
| `gold_precios_diarios` | Agregado de consumo | Una fila por día, producto y grupo de marca (el vigente ese día): precio medio, mínimo, máximo y nº de gasolineras | `MERGE` por (`fecha`, `producto`, `grupo_marca`) | 984 |

- **SCD2** en `dim_gasolinera`: `rotulo`, `grupo_marca`, `horario`, `es_24h`. **SCD1** (se sobrescriben): dirección, código postal, localidad, municipio, provincia y coordenadas.
- Todas las dimensiones tienen **miembro desconocido −1**; ninguna clave de `fact_precios` queda nula.
- Los hechos enlazan con la versión de la gasolinera vigente en la fecha del precio (`fecha BETWEEN valido_desde AND valido_hasta`).

## Cómo ejecutar

### Opción A · Con el Job (recomendada)

1. Crear el Job a partir de `jobs/job_pipeline.json` (*Jobs & Pipelines → Create → Job → ⋮ → Edit as code*, pegar el JSON y guardar). El Job lee los notebooks de este repositorio, rama `main`, con cómputo serverless.
2. **Primera ejecución, carga inicial:** *Run now with different parameters* con `fecha_inicio = 2026-05-01` y `fecha_fin = 2026-07-31`.
3. **Segunda ejecución, lote incremental:** con `fecha_inicio = 2026-08-01` y `fecha_fin = 2026-08-31` (los valores por defecto del Job).
4. Volver a lanzar el mismo lote no cambia ninguna fila (idempotencia).

Tareas del Job (10), con sus dependencias:

```
extraccion_carburantes (01a) → silver_carburantes_ (03a) → dim_gasolinera (06) → fact_precios (07) ─┐
                                        └→ dim_fecha_producto (05) ─┐                              ├→ calidad_gold (09) → consumo (10)
extraccion_brent_cambio (01b) → silver_brent_cambio (03b) ─────────┴→ fact_brent (08) ───────────┘
```

`calidad_gold` para el Job si falla alguna comprobación, y entonces no se genera el agregado de consumo. Capturas: `docs/img/grafo_jobs.png` y `docs/img/tasks_runed.png`.

### Opción B · Notebook a notebook

**Importante:** cada notebook recuerda las últimas fechas que se usaron en sus casillas. Antes de seguir, comprueba en cada uno la línea `Lote: … → …` o `Silver: … · widgets: …`. `06` y `07` se paran con un mensaje si las fechas no coinciden con el lote que hay en silver. Con el Job no hace falta: le pasa las mismas fechas a todos los notebooks.

En Databricks: **Workspace → Create → Git folder** con la URL de este repositorio. Ejecutar los notebooks de `notebooks_pipeline/` en este orden, primero con las fechas de mayo a julio en los widgets y después con las de agosto (pasos 1, 2, 5, 6 y 8–12; el 13 al final). El perfilado y las métricas del Trabajo 1 (pasos 3, 4 y 7) solo hacen falta para el informe de calidad.

| Orden | Notebook | Qué hace |
| --- | --- | --- |
| 1 | `01a_extraccion_carburantes` | API del Ministerio → JSON por día en el volumen → `bronze_precios` |
| 2 | `01b_extraccion_brent_cambio` | CSV del Brent y API Frankfurter → `bronze_brent`, `bronze_tipo_cambio` |
| 3 | `02a_perfilado_carburantes` | Perfilado de `bronze_precios` |
| 4 | `02b_perfilado_brent_cambio` | Perfilado del Brent y del tipo de cambio |
| 5 | `03a_transformacion_silver_carburantes` | 17 reglas (R01–R17) → `silver_precios`, `silver_gasolineras`, `silver_precios_cuarentena` (solo el lote) |
| 6 | `03b_silver_brent_cambio` | 7 reglas (RB01–RB07) → `silver_brent`, `silver_tipo_cambio` |
| 7 | `04_metricas_calidad` | Métricas antes/después en `calidad_metricas` e índice de calidad |
| 8 | `05_dim_fecha_producto` | `dim_fecha` y `dim_producto` |
| 9 | `06_dim_gasolinera` | `dim_gasolinera` SCD2: carga inicial si no existe; si existe, `MERGE` del lote |
| 10 | `07_fact_precios` | `dim_marcas_calidad` y `fact_precios` con `MERGE` idempotente, `OPTIMIZE` y `DESCRIBE HISTORY` |
| 11 | `08_fact_brent` | `fact_brent_diario` con `MERGE` por fecha |
| 12 | `09_calidad_gold`, `10_consumo` | Comprobaciones automáticas de gold (grano, claves, huérfanas, SCD2, sumas de control frente a silver) y agregado `gold_precios_diarios` |
| 13 | `11_preguntas_negocio` | Las 5 preguntas en SQL, con resultados e interpretación |

## Parámetros

| Parámetro | Dónde | Valor por defecto | Para qué |
| --- | --- | --- | --- |
| `fecha_inicio`, `fecha_fin` | Widgets de `00_config` (en el Job, parámetros del Job) | `2026-05-01`, `2026-07-31` en los notebooks; `2026-08-01`, `2026-08-31` en el Job | Lote que se procesa. Silver se queda con ese periodo y gold lo incorpora con `MERGE` |
| `FORZAR_FALLBACK` | `01a` | `False` | `True` para probar el plan B de precios con la muestra de Madrid |

`06_dim_gasolinera` impide cargar un lote anterior al último ya cargado (para la ejecución con un mensaje claro).

## Carga incremental e idempotencia

| Paso | `dim_gasolinera` | `fact_precios` |
| --- | --- | --- |
| Carga inicial (mayo–julio) | 11.652 filas (11.651 gasolineras + fila −1) | 2.036.885 filas insertadas |
| Lote de agosto | 37 versiones cerradas, 37 versiones nuevas y 24 gasolineras nuevas → 11.713 filas | 686.475 insertadas y 430 actualizadas (precios de gasolineras que cambian de versión) → 2.723.360 |
| Mismo lote otra vez | Sin cambios | 0 insertadas, 0 actualizadas |

`fact_brent_diario` (92 + 31 = 123 días) y `gold_precios_diarios` (736 + 248 = 984 filas) siguen el mismo patrón: el segundo `MERGE` del mismo lote no cambia nada. `09_calidad_gold` comprueba al final de cada lote que gold cuadra con silver: en agosto, 686.475 precios con la misma suma (1.218.501,610 €) y 31 días de Brent con la misma suma (2.837,79 $).

La evidencia está en las salidas de `06`, `07`, `08`, `09` y `10`, en el `DESCRIBE HISTORY` de `fact_precios` (al final de `07`) y en las ejecuciones del Job.

## Estructura del repositorio

```
Pipeline_ETL/
├── README.md
├── .gitignore
├── .databricks/commit_outputs     # qué notebooks se suben con sus salidas
├── notebooks_pipeline/            # el pipeline, numerado en orden de ejecución
│   ├── 00_config                  # catálogo, esquema, volumen, rutas y widgets
│   ├── utils_calidad              # funciones comunes de perfilado y métricas
│   ├── 01a / 01b                  # extracción → bronze
│   ├── 02a / 02b                  # perfilado
│   ├── 03a / 03b                  # limpieza → silver (por lote)
│   ├── 04_metricas_calidad        # métricas antes/después e índice de calidad
│   ├── 05_dim_fecha_producto                  # dim_fecha, dim_producto
│   ├── 06_dim_gasolinera                      # dim_gasolinera (SCD2)
│   ├── 07_fact_precios                        # dim_marcas_calidad y fact_precios (MERGE)
│   ├── 08_fact_brent                          # fact_brent_diario (MERGE)
│   ├── 09_calidad_gold                        # comprobaciones automáticas de gold
│   ├── 10_consumo                             # gold_precios_diarios                   # capa gold, calidad de gold y consumo
│   └── 11_preguntas_negocio       # preguntas de negocio en SQL
├── jobs/job_pipeline.json         # definición exportada del Job
├── herramientas/                  # descarga local de la API (PowerShell)
├── fallback/                      # muestras pequeñas para el plan B de cada fuente
├── docs/                          # propuesta, catálogo de reglas, uso de IA, imágenes
├── src/                           # reservado
└── muestras/                      # reservado
```

## Tablas de bronze y silver (`workspace.etl_carburantes`)

Bronze guarda todo lo descargado; silver contiene solo el último lote procesado.

| Capa | Tabla | Mayo–julio | Agosto | Grano |
| --- | --- | --- | --- | --- |
| Bronze | `bronze_precios` | 1.054.715 | 1.410.029 en total (123 días) | Gasolinera y día |
| Silver | `silver_precios` | 2.036.885 | 686.475 | Gasolinera, día y producto |
| Silver | `silver_gasolineras` | 11.651 | Gasolineras con datos en agosto | Gasolinera |
| Silver | `silver_precios_cuarentena` | 14 | 0 | Registro descartado, con `motivo` |
| Silver | `silver_brent`, `silver_tipo_cambio` | 92 y 92 | 31 y 31 | Día (fines de semana y festivos rellenados con el último valor) |

**Índice de calidad (Trabajo 1):** 72,95 % → 100 % en carburantes (dataset matriz) y 92,83 % → 100 % en Brent y tipo de cambio (datasets de contexto). Detalle en el notebook 04 y en `docs/img/calidad_antes_despues.png`.

## Uso de IA

Declarado en la memoria y registrado en `docs/uso_ia.md`.