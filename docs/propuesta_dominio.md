# Propuesta de dominio · Trabajo 1 ETL

**Grupo:** Adrián González Marín · Igor Mariné Ivanova

## Dominio

Precios de los carburantes en España frente al petróleo Brent, del 1 de mayo al 31 de julio de 2026 (92 días). El precio en surtidor depende en buena parte del petróleo, pero el consumidor no ve cuándo ni cuánto se traslada. El trabajo se centra en un dataset matriz, los precios diarios por gasolinera, y usa dos datasets de contexto, el Brent y el tipo de cambio EUR/USD, para expresar el petróleo en €/litro. El periodo es útil porque el Brent sube unos 37 $ y después baja unos 50 $.

## Preguntas de negocio

1. ¿Se trasladan las subidas del Brent al surtidor más rápido que las bajadas, y con cuántos días de retraso?
2. ¿Cómo evoluciona el diferencial entre el precio en surtidor y el Brent, en €/litro, en gasolina y gasóleo?
3. ¿Qué diferencia de precio hay entre grandes petroleras, low cost, hipermercados e independientes?
4. ¿Cuánto puede ahorrar un conductor eligiendo la gasolinera más barata de su municipio (municipios con 5 o más gasolineras)?
5. ¿Existe un «efecto lunes» en los precios?

## Fuentes

| Fuente | Papel | Formato | Acceso | Licencia | Clave de cruce |
| --- | --- | --- | --- | --- | --- |
| Precios por gasolinera (Ministerio para la Transición Ecológica) | Matriz | API REST, JSON | [energia.serviciosmin.gob.es](https://energia.serviciosmin.gob.es/ServiciosRestCarburantes/PreciosCarburantes) (EstacionesTerrestresHist) | Reutilización del sector público, citando la fuente | fecha; id_eess, id_municipio, id_provincia |
| Brent diario (EIA, vía datasets/oil-prices) | Contexto | CSV | [github.com/datasets/oil-prices](https://github.com/datasets/oil-prices) (brent-daily.csv) | ODC-PDDL-1.0 (dominio público) | fecha |
| Tipo de cambio EUR/USD (BCE, vía Frankfurter) | Contexto | API REST, JSON | [api.frankfurter.dev/v1](https://api.frankfurter.dev/v1/) (base EUR, USD) | API MIT; tipos públicos del BCE | fecha |

Tres fuentes, dos de ellas por API REST, y dos formatos (JSON y CSV). Se cruzan por fecha.
