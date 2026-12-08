# Catálogo de reglas de limpieza y cuarentena · Trabajo 1 ETL

24 reglas en total. Cada ID aparece igual en su celda del notebook, con su comprobación, y en la memoria (sección 7).

- **R01–R17**: dataset matriz (precios por gasolinera) · `03a_transformacion_silver_carburantes`
- **RB01–RB07**: datasets de contexto (Brent y tipo de cambio) · `03b_silver_brent_cambio`

Acciones: **Corregir** (se transforma el valor), **Marcar** (se añade una columna indicadora y el valor no se toca), **Enriquecer** (se añade una columna derivada), **Filtrar** (se acota al periodo) y **Cuarentena** (la fila se aparta a `silver_<entidad>_cuarentena` con su `motivo` y `fecha_cuarentena`).

## Dataset matriz · precios por gasolinera (R01–R17)

Las reglas se ejecutan en orden lógico, no numérico: primero estructura, después tipos y al final marcas y validaciones. R04 va antes que R01 para convertir solo los precios que se conservan.

| ID | Tabla.columna | Regla aplicada | Dimensión | Acción | Filas afectadas |
| --- | --- | --- | --- | --- | --- |
| R01 | precios.precio | Coma → punto y `decimal(5,3)` | Validez | Corregir | 2.036.899, 0 fallos |
| R02 | todas | `""` → nulo | Completitud | Corregir | 52.939 + 19.592 precios |
| R03 | precios.fecha | Texto → tipo fecha | Validez | Corregir | 1.054.715, 0 fallos |
| R04 | precios.precio_* | Solo gasolina 95 y gasóleo A, una fila por producto (`explode`) | Completitud | Corregir | 1.054.715 → 2.036.899 filas |
| R05 | precios.precio | Fuera de 1,10–2,30 €/l → cuarentena | Exactitud | Cuarentena | 14 |
| R06 | gasolineras.latitud, longitud | Fuera de España → nulo + `coordenadas_validas` | Validez | Marcar | 92 (1 gasolinera) |
| R07 | gasolineras.rotulo | `trim` + mayúsculas | Consistencia | Corregir | 3.651 → 3.597 rótulos |
| R08 | gasolineras.rotulo | Sin información (`SIN ROTULO`, `(SIN RÓTULO)`…) → `SIN RÓTULO` | Validez | Corregir | 2.184 |
| R09 | gasolineras.rotulo | Rótulo → `grupo_marca` (petrolera, independiente, low cost, hipermercado) | Consistencia | Corregir | 11.651 gasolineras |
| R10 | gasolineras.remision | Mayúsculas | Consistencia | Corregir | 685.259 |
| R11 | gasolineras.tipo_venta | `es_venta_publica = false` | Validez | Marcar | 365 |
| R12 | precios.(fecha, id_eess, producto) | Duplicados exactos y por clave (`row_number`) | Unicidad | Corregir | 0 |
| R13 | gasolineras.id_eess | Una fila por gasolinera, la más reciente (`Window` + `row_number`) | Consistencia | Corregir | 1.054.715 → 11.651 |
| R14 | precios.precio | Salto ≥ 0,10 € que vuelve al día siguiente (`LAG`/`LEAD`) | Exactitud | Marcar | 91 (78 gasolineras) |
| R15 | precios.precio | Mismo precio todos los días (≥ 30) | Actualidad | Marcar | 28 series, 2.149 filas |
| R16 | precios.id_eess | Precio sin gasolinera en el maestro → cuarentena | Integridad referencial | Cuarentena | 0 |
| R17 | gasolineras.horario | `es_24h` si el horario es `L-D: 24H` | Validez | Enriquecer | 476.035 |

**Resultado:** `silver_precios` (2.036.885 filas: gasolinera, día y producto), `silver_gasolineras` (11.651) y `silver_precios_cuarentena` (14, motivo `precio_fuera_rango`). Conservación comprobada con `assert`: 2.036.885 + 14 = 2.036.899.

## Datasets de contexto · Brent y tipo de cambio (RB01–RB07)

| ID | Tabla.columna | Regla aplicada | Dimensión | Acción | Filas afectadas |
| --- | --- | --- | --- | --- | --- |
| RB01 | brent.Date, Price · tipo_cambio.fecha, tasa | Texto → `date`, `decimal(10,2)` y `decimal(10,4)`; nombres en snake_case | Validez / Consistencia | Corregir | 9.137 + 70, 0 fallos |
| RB02 | brent.Date | Filtrar del 24-abr (margen para RB05) al 31-jul | Validez (contenido) | Filtrar | 9.137 → 69 |
| RB03 | brent.precio · tipo_cambio.tasa | Fecha no válida, no numérico o fuera de rango (Brent 20–200 $; tasa 0,8–1,6) → cuarentena | Validez (contenido) | Cuarentena | 0 |
| RB04 | brent.fecha · tipo_cambio.fecha | Duplicados exactos y por fecha (`row_number`, la carga más reciente) | Unicidad | Corregir | 0 |
| RB05 | brent.precio · tipo_cambio.tasa | Calendario de 92 días + último valor conocido (`last` con `ignorenulls`) + `es_relleno` | Completitud | Corregir y marcar | 28 Brent · 27 tipo de cambio |
| RB06 | brent.precio_eur_barril, precio_eur_litro | USD/barril ÷ `usd_por_eur`, y ÷ 158,987 litros | Consistencia (unidades) | Enriquecer | 92 |
| RB07 | brent.posible_atipico | Variación diaria > 8 % sobre días observados | Exactitud | Marcar | 4 |

**Resultado:** `silver_brent` (92 filas, con el Brent en USD, €/barril y €/litro) y `silver_tipo_cambio` (92). Las tablas de cuarentena existen con la misma estructura, pero están vacías: ninguna fila incumple las reglas. Conservación comprobada con `assert`: 69 + 0 = 69 y 70 + 0 = 70.

## Restricciones Delta

Además de las reglas, las tablas silver tienen restricciones `CHECK` y `NOT NULL`. Las celdas finales de 03a demuestran que Delta rechaza un dato inválido.
