# Pipeline ETL · calidad e ingesta del dato 
# Precios de los carburantes frente al Brent

Trabajo en grupo 1 de **Extracción, Transformación y Carga (ETL)** · Máster en Ciencia de Datos e IA · CUNEF Universidad · 2026-27
Grupo: **Adrián González Marín** · **Igor Mariné Ivanova**

Pipeline de ingesta y calidad del dato en Databricks (arquitectura medallion, capas bronze y silver) sobre el precio diario de los carburantes en España y el precio del petróleo, del **1 de mayo al 31 de julio de 2026** (92 días).

## Preguntas de negocio

1. ¿Se trasladan las subidas del Brent al surtidor más rápido que las bajadas, y con cuántos días de retraso?
2. ¿Cómo evoluciona el diferencial entre el precio en surtidor y el Brent, en €/litro, en gasolina y gasóleo?
3. ¿Qué diferencia de precio hay entre grandes petroleras, low cost, hipermercados e independientes?
4. ¿Cuánto puede ahorrar un conductor eligiendo la gasolinera más barata de su municipio (municipios con 5 o más gasolineras)?
5. ¿Existe un «efecto lunes» en los precios?

## Fuentes y licencias

| Fuente | Formato | Acceso | Licencia |
| --- | --- | --- | --- |
| Precios por gasolinera y día (Ministerio para la Transición Ecológica) | API REST, JSON | `https://energia.serviciosmin.gob.es/ServiciosRestCarburantes/PreciosCarburantes` (`EstacionesTerrestresHist/{DD-MM-AAAA}`) | Reutilización de la información del sector público, citando la fuente |
| Brent diario en USD (EIA, vía datasets/oil-prices) | CSV | `https://raw.githubusercontent.com/datasets/oil-prices/main/data/brent-daily.csv` | ODC-PDDL-1.0 (dominio público) |
| Tipo de cambio EUR/USD (BCE, vía Frankfurter) | API REST, JSON | `https://api.frankfurter.dev/v1/{inicio}..{fin}?base=EUR&symbols=USD` | API con licencia MIT; tipos públicos del BCE |

La clave de cruce entre las tres fuentes es la **fecha**. Dentro de los precios: `id_eess` (gasolinera), `id_municipio` e `id_provincia`.

## Requisitos

- Databricks Free Edition (cómputo serverless). Catálogo `workspace`; el esquema `etl_carburantes` y el volumen `raw` los crea `00_config`.
- Ninguna clave de API: las tres fuentes son abiertas.
- Si Databricks no tiene salida a Internet, cada extracción usa automáticamente su copia de `fallback/` (plan B).

## Cómo ejecutar

1. En Databricks: **Workspace → Create → Git folder** con la URL de este repositorio.
2. Abrir `notebooks_pipeline/` y ejecutar los notebooks **en este orden** (cada uno con *Run all*). Todos cargan `00_config` y `utils_calidad` con `%run`:

| Orden | Notebook | Qué hace | Tiempo aproximado |
| --- | --- | --- | --- |
| 1 | `01a_extraccion_carburantes` | API del Ministerio → JSON por día en el volumen → `bronze_precios` | ~40 min la primera vez (92 llamadas); después, no vuelve a descargar los días que ya existen |
| 2 | `01b_extraccion_brent_cambio` | CSV del Brent y API Frankfurter → `bronze_brent`, `bronze_tipo_cambio` | 1–2 min |
| 3 | `02a_perfilado_carburantes` | Perfilado de `bronze_precios` y lista de problemas | 3–5 min |
| 4 | `02b_perfilado_brent_cambio` | Perfilado del Brent y del tipo de cambio | 1–2 min |
| 5 | `03a_transformacion_silver_carburantes` | 17 reglas (R01–R17) → `silver_precios`, `silver_gasolineras`, `silver_precios_cuarentena` | 3–5 min |
| 6 | `03b_silver_brent_cambio` | 7 reglas (RB01–RB07) → `silver_brent`, `silver_tipo_cambio` y sus cuarentenas | 1–2 min |
| 7 | `04_metricas_calidad` | Métricas antes/después en `calidad_metricas`, `assert`, índice de calidad y gráfico | 5–10 min |

Todas las escrituras son idempotentes (`overwrite`): se puede volver a ejecutar cualquier notebook sin duplicar datos.

## Parámetros

| Parámetro | Dónde | Valor por defecto | Para qué |
| --- | --- | --- | --- |
| `fecha_inicio`, `fecha_fin` (widgets) | `00_config` | `2026-05-01`, `2026-07-31` | Periodo de estudio, común a todo el pipeline. Para una prueba rápida se puede reducir el periodo |
| `FORZAR_FALLBACK` | `01a` | `False` | `True` para probar el plan B de precios (muestra de Madrid, 3 días) |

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
│   ├── 03a / 03b                  # limpieza → silver
│   └── 04_metricas_calidad        # métricas antes/después e índice de calidad
├── fallback/                      # copias pequeñas para el plan B de cada fuente
├── docs/                          # propuesta, catálogo de reglas, uso de IA, gráficos
├── scripts/                       # descarga local de la API (plan B alternativo)
├── src/                           # reservado
└── muestras/                      # reservado
```

## Tablas resultantes (`workspace.etl_carburantes`)

| Capa | Tabla | Filas | Grano |
| --- | --- | --- | --- |
| Bronze | `bronze_precios` | 1.054.715 | Gasolinera y día |
| Bronze | `bronze_brent` | 9.137 | Día de mercado (1987–2026) |
| Bronze | `bronze_tipo_cambio` | 70 | Día laborable del BCE (24-abr a 31-jul) |
| Silver | `silver_precios` | 2.036.885 | Gasolinera, día y producto (gasolina 95 E5 y gasóleo A) |
| Silver | `silver_gasolineras` | 11.651 | Gasolinera |
| Silver | `silver_brent` | 92 | Día (Brent en USD, €/barril y €/litro) |
| Silver | `silver_tipo_cambio` | 92 | Día |
| Silver | `silver_precios_cuarentena`, `silver_brent_cuarentena`, `silver_tipo_cambio_cuarentena` | 14 · 0 · 0 | Registro descartado, con `motivo` |
| Calidad | `calidad_metricas` | 32 | Métrica (valor antes y después) |

**Índice de calidad:** 72,95 % → 100 % en carburantes (dataset matriz) y 92,83 % → 100 % en Brent y tipo de cambio (datasets de contexto). Detalle en el notebook 04 y en `docs/img/calidad_antes_despues.png`.

## Uso de IA

Declarado en la memoria y registrado en `docs/uso_ia.md`.
