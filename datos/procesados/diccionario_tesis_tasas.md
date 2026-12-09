# Diccionario de datos: tesis sobre la TPM y las tasas del sistema financiero

**Paper base:** Sánchez Dávila, Muñoz Henríquez y Gálvez Gamboa (2023), "Impacto de la tasa de referencia de política monetaria en las tasas de interés del sistema financiero: evidencia para Colombia", *Lecturas de Economía* 100: 135-168. https://doi.org/10.17533/udea.le.n100a353826

**Modelo del paper:** MCE lineal uniecuacional para cada tasa bancaria R(i,t) frente a la TPM. Largo plazo R(i,t) = β0 + β1·TPM(t) + µ, estimado con FMOLS (Phillips y Hansen, 1990); corto plazo ΔR(i,t) = c + α·µ(t-1) + Σ θj·ΔTPM(t-j) + Σ γj·ΔR(t-j) + v. Pruebas ADF, PP y ADF-GLS; cointegración de Engle-Granger y Johansen; rezagos por SIC (4 en todos los casos). Efectividad temporal = -(β1-θ0)/α meses; efectividad contemporánea = θ0/β1. Muestra mensual de mayo 2002 a abril 2023 (252 meses); robustez de enero 2005 a abril 2023.

**Archivos**

| Archivo | Qué es |
| --- | --- |
| `R/tesis_01_descarga.R` | Descarga los crudos (Banrep y SFC) a `datos/crudos/tesis_tasas/` |
| `R/tesis_02_limpieza.R` | Construye la base mensual y la comparación con la Tabla 2 |
| `datos/procesados/tesis_tasas_mensual.csv` | Base mensual, mayo 2002 a diciembre 2026 (una fila por mes, `fecha` = primer día del mes) |
| `resultados/tesis_validacion_tabla2.csv` | Estadísticas de la base en la muestra del paper frente a la Tabla 2 |

Fecha de descarga: 2026-12-09. Todas las tasas están en porcentaje efectivo anual.

## Variables

| Variable | Paper | Serie y fuente | Construcción | Cobertura |
| --- | --- | --- | --- | --- |
| `tipm` | TIPM, tasa de referencia del Banrep | Banrep, tasa de política monetaria diaria (SUAMECA id 59) | Promedio de los días del mes | 2002-05 a 2026-12 |
| `tipm_fin_mes` | (alternativa) | Igual | Último dato del mes | 2002-05 a 2026-12 |
| `r1` | Corporativo hasta 360 días | SFC, F088 comercial preferencial o corporativo, 31-365 días (subcuenta 50); F414 "Comercial preferencial o corporativo", hasta 1 año | Promedio ponderado por monto desembolsado de todas las entidades y semanas del mes | 2002-05 a 2026-09 |
| `r2` | Comercial hasta 360 días | F088 comercial ordinario, 1-30 y 31-365 días (subcuentas 5 y 10); F414 "Comercial ordinario", hasta 1 año | Igual | 2002-05 a 2026-09 |
| `r3` | Consumo hasta 360 días | F088 consumo, 31-365 días (subcuenta 10); F414 "Consumo", hasta 1 año | Igual | 2002-05 a 2026-09 |
| `r4` | Corporativo 360-1095 días | F088 preferencial, 366-1095 días (60); F414 más de 1 y hasta 3 años | Igual | 2002-05 a 2026-09 |
| `r5` | Corporativo mayor a 1096 días | F088 preferencial, 1096-1825 y más de 1825 días (70 y 80); F414 más de 3 años | Igual | 2002-05 a 2026-09 |
| `r6` | Comercial 360-1095 días | F088 ordinario, 366-1095 días (20); F414 más de 1 y hasta 3 años | Igual | 2002-05 a 2026-09 |
| `r7` | Comercial mayor a 1096 días | F088 ordinario, 1096-1825 y más de 1825 días (30 y 40); F414 más de 3 años | Igual | 2002-05 a 2026-09 |
| `r8` | Consumo 360-1095 días | F088 consumo, 366-1095 días (20); F414 más de 1 y hasta 3 años | Igual | 2002-05 a 2026-09 |
| `r9` | Consumo mayor a 1096 días | F088 consumo, 1096-1825 y más de 1825 días (30 y 40); F414 más de 3 años | Igual | 2002-05 a 2026-09 |
| `r10` | Depósitos a plazo hasta 30 días | Banrep, CDT a 30 días diaria (id 17290) y su monto (17311) | Promedio del mes ponderado por monto | **2008-04** a 2026-12 |
| `r11` | Depósitos a plazo hasta 180 días | Banrep, CDT a 180 días semanal (id 67) | Promedio de las semanas del mes | 2002-05 a 2026-12 |
| `r12` | Depósitos a plazo hasta 360 días | Banrep, CDT a 360 días semanal (id 68) | Promedio de las semanas del mes | 2002-05 a 2026-12 |
| `r13` | Depósitos a plazo mayor a 360 días | Banrep, CDT superiores a 360 días diaria (id 17300) y su monto (17321) | Promedio del mes ponderado por monto | **2008-04** a 2026-12 |
| `r11_diaria`, `r12_diaria` | (control) | Banrep, CDT 180 y 360 diarias (ids 239, 240) con sus montos | Promedio ponderado por monto | 2008-04 a 2026-12 |
| `col_consumo`, `col_ordinario`, `col_preferencial` | (control, sin plazo) | Banrep, tasas de colocación mensuales (ids 15126, 15128, 15129) | Dato oficial del Banrep | 2002-05 a 2026-10 |
| `fuente_activas` | | "SFC F088" hasta 2022-06, "SFC F414" desde 2022-07 | | |

Fuentes en línea: Banrep SUAMECA (`https://suameca.banrep.gov.co/estadisticas-economicas/`); SFC en datos.gov.co, Formato 088 `https://www.datos.gov.co/resource/yvb2-ppaa` y Formato 414 `https://www.datos.gov.co/resource/w9zh-vetq`.

## Qué tan exacta es la réplica (muestra mayo 2002 a abril 2023)

Comparación completa en `resultados/tesis_validacion_tabla2.csv`. Resumen (media de la base / media del paper):

- **Iguales o casi iguales:** TPM (5,55 / 5,51; mín. y máx. idénticos, 1,75 y 13), R1 (9,27 / 9,27, misma desviación y máximo), R4 (9,92 / 9,92, mismo máximo), R3 (22,29 / 22,26), R6 (13,93 / 13,85), R8 (23,26 / 23,37), R5 (10,23 / 10,14), R11 (6,35 / 6,14), R12 (6,79 / 6,45). Correlaciones con la TPM a menos de 0,01 de las del paper en R1, R3, R4, R5, R6, R8 y R11.
- **Diferencias que hay que tener en cuenta:**
  - R2 (13,33 / 12,57; correlación 0,83 / 0,91), R7 (12,90 / 13,74) y R9 (19,74 / 20,96). Probé variantes (sin el tramo de 1-30 días, solo el tramo de 1096-1825 días, solo bancos) y ninguna cuadra en todo; el paper no dice qué entidades ni qué tramos agregó. Quedan con la definición más literal de la Tabla 1.
  - R10 y R13: las series de CDT a 30 días y a más de 360 días del Banrep empiezan en abril de 2008, así que la base tiene 181 de los 252 meses del paper. El paper no dice de dónde salen los datos de 2002-2008. Pendiente: buscar las tasas de captación por plazo del Formato 441 anteriores a 2008 (la SFC solo publica en datos.gov.co desde 2018).
  - Nota de la Tabla 5 del paper: para las tasas pasivas "se trabaja con la periodicidad de la tasa equivalente" (por eso β1 = 0,02 en R10). Para replicar esa tabla hay que convertir la tasa EA al plazo del depósito: i_plazo = (1 + EA/100)^(días/365) - 1. La base guarda la tasa EA.

## Cambios de metodología que afectan la ampliación

1. **Formato 088 a Formato 414 (julio de 2022).** La SFC cambió el reporte de tasas activas. El F414 trae más detalle (producto, plazo, tipo de persona, tamaño de empresa, garantía) y otros tramos de plazo (hasta 30 días, 30 días a 1 año, 1-3, 3-5, 5-7 y más de 7 años). Para empalmar se excluyen tarjetas de crédito y sobregiros, que en el F088 no estaban dentro de consumo ni comercial. Se recomienda una dummy de cambio de formato desde 2022-07 o comprobar la estabilidad con un quiebre en esa fecha.
2. **Plazos:** en el F088 el corto plazo es 31-365 días (más 1-30 días para el comercial ordinario) y en el F414 es hasta 1 año. Los cortes de 360/365 y 1095/1096 días del paper son los del F088.
3. **Libranza y bajo monto:** en el F088 la libranza (desde 2013) y el consumo de bajo monto (desde 2015) se reportan aparte del consumo; en el F414 están dentro de "Consumo" (productos "Libranza otros", "Créditos de consumo de bajo monto"). La base los deja dentro de R3, R8 y R9 desde 2022-07; se pueden excluir en `R/tesis_02_limpieza.R` con el campo `producto_de_cr_dito`.

## Últimos datos disponibles (descarga del 2026-12-09)

- TPM: 9 de diciembre de 2026 (12,25 %). Diciembre de 2026 es un mes incompleto: excluirlo de las estimaciones.
- CDT (R10-R13): 4 de diciembre de 2026 (diarias) y semana del 13 de diciembre de 2026 (semanales). Diciembre también incompleto.
- Tasas activas (R1-R9): semana del 25 de septiembre de 2026 (última publicada por la SFC en datos.gov.co). La serie oficial del Banrep sin plazo llega a octubre de 2026.
- Muestra ampliada utilizable para todas las series: mayo 2002 (abril 2008 para R10 y R13) a septiembre de 2026.

## Cómo reproducir

1. En RStudio, abrir `INVGROUPIAGERA.Rproj`.
2. `source("R/tesis_01_descarga.R")`. Tarda unos 15 minutos la primera vez (el Formato 414 se baja semana a semana y queda guardado; las siguientes corridas solo bajan lo nuevo). Si sale el error "unable to get local issuer certificate" con el Banrep, ver la nota al inicio del script.
3. `source("R/tesis_02_limpieza.R")`.

Los crudos (`datos/crudos/tesis_tasas/`) no se suben al repositorio (regla del `.gitignore`: se regeneran con el código).
