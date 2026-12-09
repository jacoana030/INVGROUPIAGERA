# Diccionario de datos: tesis sobre la TPM y las tasas del sistema financiero

**Paper base:** Sánchez Dávila, Muñoz Henríquez y Gálvez Gamboa (2023), "Impacto de la tasa de referencia de política monetaria en las tasas de interés del sistema financiero: evidencia para Colombia", *Lecturas de Economía* 100: 135-168. https://doi.org/10.17533/udea.le.n100a353826

**Modelo del paper:** MCE lineal uniecuacional para cada tasa bancaria R(i,t) frente a la TPM. Largo plazo R(i,t) = β0 + β1·TPM(t) + µ, estimado con FMOLS (Phillips y Hansen, 1990); corto plazo ΔR(i,t) = c + α·µ(t-1) + Σ θj·ΔTPM(t-j) + Σ γj·ΔR(t-j) + v. Pruebas ADF, PP y ADF-GLS; cointegración de Engle-Granger y Johansen; rezagos por SIC (4 en todos los casos). Efectividad temporal = -(β1-θ0)/α meses; efectividad contemporánea = θ0/β1. Muestra mensual de mayo 2002 a abril 2023 (252 meses); robustez de enero 2005 a abril 2023.

## Archivos y orden de ejecución

| Paso | Archivo | Qué hace |
| --- | --- | --- |
| 1 | `R/tesis_01_descarga.R` | Baja TPM y CDT del Banrep y tasas activas de la SFC (Formatos 088 y 414) a `datos/crudos/tesis_tasas/` |
| 2 | `R/tesis_02_cdt_historico.R` | Baja y lee el histórico diario de captación de la SFC (2002-2008) y arma `datos/procesados/tesis_cdt_historico_mensual.csv` |
| 3 | `R/tesis_03_limpieza.R` | Construye `datos/procesados/tesis_tasas_mensual.csv` y `resultados/tesis_validacion_tabla2.csv` |

Fecha de descarga: 2026-12-09. Todas las tasas están en porcentaje efectivo anual. Paquetes de CRAN: httr, jsonlite, dplyr, readr, tidyr, readxl.

## Variables de la base mensual

| Variable | Paper | Serie y fuente | Construcción | Cobertura |
| --- | --- | --- | --- | --- |
| `tipm` | TIPM | Banrep, tasa de política monetaria diaria (SUAMECA id 59) | Promedio de los días del mes | 2002-05 a 2026-12 |
| `tipm_fin_mes` | (alternativa) | Igual | Último dato del mes | 2002-05 a 2026-12 |
| `r1` | Corporativo hasta 360 días | SFC: F088 comercial preferencial o corporativo, 31-365 días (subcuenta 50); F414 "Comercial preferencial o corporativo", 31 días a 1 año | Promedio ponderado por monto desembolsado de las entidades y semanas del mes | 2002-05 a 2026-09 |
| `r2` | Comercial hasta 360 días | F088 comercial ordinario, 31-365 días (10); F414 "Comercial ordinario", 31 días a 1 año | Igual | 2002-05 a 2026-09 |
| `r3` | Consumo hasta 360 días | F088 consumo, 31-365 días (10); F414 "Consumo", 31 días a 1 año | Igual | 2002-05 a 2026-09 |
| `r4` | Corporativo 360-1095 días | F088 preferencial, 366-1095 días (60); F414 más de 1 y hasta 3 años | Igual | 2002-05 a 2026-09 |
| `r5` | Corporativo mayor a 1096 días | F088 preferencial, 1096-1825 y más de 1825 días (70 y 80); F414 más de 3 años | Igual | 2002-05 a 2026-09 |
| `r6` | Comercial 360-1095 días | F088 ordinario, 366-1095 días (20); F414 más de 1 y hasta 3 años | Igual | 2002-05 a 2026-09 |
| `r7` | Comercial mayor a 1096 días | F088 ordinario, 1096-1825 y más de 1825 días (30 y 40); F414 más de 3 años | Igual | 2002-05 a 2026-09 |
| `r8` | Consumo 360-1095 días | F088 consumo, 366-1095 días (20); F414 más de 1 y hasta 3 años | Igual | 2002-05 a 2026-09 |
| `r9` | Consumo mayor a 1096 días | F088 consumo, 1096-1825 y más de 1825 días (30 y 40); F414 más de 3 años | Igual | 2002-05 a 2026-09 |
| `r10` | Depósitos a plazo hasta 30 días | Empalme: SFC, histórico diario de captación (2002-05 a 2008-03), y Banrep, CDT a 30 días (id 17290 con su monto, id 17311) desde 2008-04 | Ver la sección sobre R10 y R13 | 2002-05 a 2026-12 |
| `r11` | Depósitos a plazo hasta 180 días | Banrep, CDT a 180 días semanal (id 67) | Promedio de las semanas del mes | 2002-05 a 2026-12 |
| `r12` | Depósitos a plazo hasta 360 días | Banrep, CDT a 360 días semanal (id 68) | Promedio de las semanas del mes | 2002-05 a 2026-12 |
| `r13` | Depósitos a plazo mayor a 360 días | Empalme: SFC, histórico (2002-05 a 2008-03), y Banrep, CDT superiores a 360 días (id 17300 con su monto, id 17321) desde 2008-04 | Ver la sección sobre R10 y R13 | 2002-05 a 2026-12 |
| `r10_banrep`, `r13_banrep` | (control) | Solo la serie del Banrep, sin empalme | Ponderada por monto | 2008-04 a 2026-12 |
| `r11_diaria`, `r12_diaria` | (control) | Banrep, CDT 180 y 360 diarias (ids 239, 240) con sus montos | Ponderada por monto | 2008-04 a 2026-12 |
| `col_consumo`, `col_ordinario`, `col_preferencial` | (control, sin plazo) | Banrep, tasas de colocación mensuales oficiales (ids 15126, 15128, 15129) | Dato oficial | 2002-05 a 2026-10 |
| `fuente_activas` | | "SFC F088" hasta 2022-06, "SFC F414" desde 2022-07 | | |
| `fuente_r10_r13` | | "SFC promedio simple" hasta 2008-03, "Banrep ponderado" desde 2008-04 | | |

Fuentes en línea: Banrep SUAMECA (`https://suameca.banrep.gov.co/estadisticas-economicas/`); SFC en datos.gov.co, Formato 088 (`https://www.datos.gov.co/resource/yvb2-ppaa`) y Formato 414 (`https://www.datos.gov.co/resource/w9zh-vetq`); SFC, histórico de captación (`https://www.superfinanciera.gov.co/publicaciones/10115113/datos-historicos-tasas-de-interes-de-captacion-e-indicadores-de-liquidez/`).

## Qué entidades se suman en las tasas activas (R1 a R9)

**Regla:** se suman los establecimientos de crédito que reportan a la SFC, salvo las instituciones oficiales especiales y las corporaciones financieras.

| Código SFC | Tipo de entidad | ¿Se incluye? | Participación en el monto desembolsado del F088, 2002-2022 (consumo / ordinario / preferencial) |
| --- | --- | --- | --- |
| 1 | Bancos | Sí | 93,0 % / 85,8 % / 98,9 % |
| 4 | Compañías de financiamiento | Sí | 4,7 % / 13,7 % / 0,9 % |
| 32 | Cooperativas financieras | Sí | 2,4 % / 0,3 % / 0,0 % |
| 22 | Instituciones oficiales especiales (por ejemplo, Bancóldex o Findeter) | No | 0,0 % / 0,2 % / 0,2 % |
| 2 | Corporaciones financieras | No | No reportaban el F088; solo aparecen en el F414 |

Cada tasa es el promedio ponderado por monto desembolsado de esas entidades en todas las semanas del mes: suma(tasa × monto) / suma(monto).

**Por qué esta regla.** Es la que reproduce la serie oficial del Banco de la República. Si se suman todos los plazos de cada modalidad con esta regla, la tasa mensual queda en promedio a 0,06 pp de la serie oficial del Banrep en consumo y en crédito preferencial entre 2002 y 2022, y a menos de 0,3 pp entre 2022 y 2026. Si se usan solo bancos, el error medio sube a entre 0,12 y 0,45 pp. El Banrep tampoco incluye el tramo de 1 a 30 días en su serie de comercial ordinario, por eso el corto plazo empieza en 31 días en todas las modalidades.

## Por qué R2, R7 y R9 no son idénticas a las del paper

En la muestra del paper (mayo 2002 a abril 2023), la media de la base frente a la del paper es: R2 13,17 / 12,57; R7 12,95 / 13,74; R9 19,74 / 20,96. Las otras seis tasas activas quedan a menos de 0,15 pp en la media.

1. **El paper no documenta la agregación.** Solo dice que los datos son "del Banrep". El Banrep no publica estas tasas por plazo, así que los autores tuvieron que agregar ellos mismos los datos de la SFC, y no dicen qué entidades, qué tramos ni qué ponderación usaron. La base usa la regla que reproduce la serie oficial del Banrep (sección anterior).
2. **Son los mercados más pequeños.** El crédito comercial ordinario y el de consumo a más de 3 años tienen pocos desembolsos por semana y cambian mucho de composición. En esos mercados, cualquier decisión menor (juntar o no los tramos de 1096-1825 y de más de 1825 días, ponderar por monto o promediar) mueve la media cerca de 1 pp. En R1, R4, R6 y R8, que son mercados grandes, la base coincide con el paper.
3. **Pruebas hechas.** Ninguna variante cuadra con las tres tasas a la vez: con solo bancos, R2 da 12,79, R7 12,50 y R9 19,73; sin el tramo de 1-30 días, R2 da 13,14; con solo el tramo 1096-1825 días, R7 da 14,15 y R9 20,73. Una pista: el mínimo de R9 en el paper (16,03) es casi igual al del tramo 1096-1825 días solo (16,05), lo que sugiere que los autores pudieron usar solo ese tramo en consumo, aunque la media tampoco cuadra del todo.
4. **Qué hacer en la tesis.** Usar la regla documentada (reproducible y alineada con el Banrep) y reportar estas diferencias como limitación de la réplica. Si se quiere cerrar la duda, escribir a los autores para preguntarles cómo agregaron los datos.

## R10 y R13: empalme 2002-2008

El Banrep publica los CDT a 30 días y a más de 360 días solo desde abril de 2008. Para 2002-2008 se usa el reporte diario de tasas de captación de la SFC (Formato 441; de enero a marzo de 2008, Formato 133). Esos archivos traen la tasa de cada entidad pero no el monto captado, así que la tasa del sistema es el promedio simple de las entidades que reportaron ese día (unas 20 a 23 en promedio) y luego el promedio del mes. Para mayo-septiembre de 2002 solo existe el consolidado por tipo de entidad (`tbs1.xls`), y se promedian los tipos de entidad.

- **Con el empalme, R10 y R13 reproducen la Tabla 2:** R10 tiene media 3,00 / 2,95 y desviación 2,17 / 2,15; R13 tiene media 7,48 / 7,38 y desviación 2,80 / 2,78. Eso sugiere que el paper usó una construcción parecida.
- **Advertencia:** entre abril y diciembre de 2008, cuando hay datos de las dos fuentes, el promedio simple queda 3,2 pp por debajo de la serie ponderada del Banrep en R10 y 1,5 pp en R13 (las entidades pequeñas pagan tasas más bajas a 30 días). Hay un cambio de nivel en abril de 2008. Recomendación: incluir una dummy desde 2008-04 en las ecuaciones de R10 y R13, o estimarlas también con `r10_banrep` y `r13_banrep` (desde 2008-04) como prueba de robustez.
- Nota de la Tabla 5 del paper: para las tasas pasivas "se trabaja con la periodicidad de la tasa equivalente" (por eso β1 = 0,02 en R10). Para replicar esa tabla hay que convertir la tasa EA al plazo del depósito: i_plazo = (1 + EA/100)^(días/365) - 1. La base guarda la tasa EA.

## El cambio del Formato 088 al Formato 414 (julio de 2022)

**Qué es.** Las tasas activas por plazo salen de un reporte que los bancos envían cada semana a la SFC. Hasta el 24 de junio de 2022 ese reporte fue el Formato 088, "Informe semanal - tasas de interés activas". Desde el 1 de julio de 2022 es el Formato 414 (proforma F.1000-144), "Tasas de interés activas por tipo de crédito". La SFC lo propuso en un proyecto de circular de noviembre de 2021 para "conocer el comportamiento de los distintos tipos de crédito" con más detalle, y derogó el 088.

**Qué cambió.**

| | Formato 088 (2002-05 a 2022-06) | Formato 414 (desde 2022-07) |
| --- | --- | --- |
| Detalle | Entidad, modalidad y tramo de plazo | Entidad, modalidad, producto, plazo, tipo de persona, sexo, tamaño de empresa, garantía, tipo de tasa, rango de monto, municipio y actividad económica (CIIU) |
| Tramos de plazo | 31-365, 366-1095, 1096-1825 y más de 1825 días | Hasta 30 días, de 30 días a 1 año, 1-3, 3-5, 5-7 y más de 7 años (en consumo hay más tramos) |
| Tarjetas de crédito y sobregiros | Aparte ("otras modalidades") | Dentro de consumo y comercial |
| Libranza y consumo de bajo monto | Aparte (desde 2013 y 2015) | Dentro de consumo |
| Corporaciones financieras | No reportaban | Sí reportan |
| Tamaño | Unas 700 filas por semana | Unas 480.000 filas por semana |

**Cómo lo maneja la base.** Se suman las mismas entidades (1, 4 y 32), se sacan las tarjetas de crédito y los sobregiros comerciales, y se usan los tramos de plazo equivalentes. Con eso, la tasa por modalidad queda a menos de 0,3 pp de la serie oficial del Banrep también después de 2022.

**Qué efecto tiene en las series.** Entre junio y julio de 2022 la TPM subió 1,5 pp y la tasa oficial de consumo del Banrep 1,6 pp. En la base, R3 (consumo hasta 360 días) sube 5,8 pp (de 23,84 a 29,63), así que buena parte del salto viene del cambio de formato: en el 414 el consumo de corto plazo incluye productos de tasa alta (libre inversión a corto plazo, crédito rotativo, bajo monto) que en el 088 no estaban o se reportaban aparte. El paper también tiene ese salto: su máximo de R3 (35,11) está en el periodo del 414 y es parecido al de la base (36,34). En R5 (corporativo a más de 3 años) el 414 trae pocas operaciones y la serie se vuelve más volátil. Las demás series cambian en línea con la TPM.

**Qué recomiendo para la tesis.** (1) Una dummy de nivel desde 2022-07 en las ecuaciones de R1 a R9; (2) una prueba de quiebre estructural en esa fecha (Chow, o Gregory-Hansen para la cointegración); y (3) como robustez, estimar con la muestra hasta junio de 2022 y comparar. El F414 también abre una extensión: separar las tasas por tamaño de empresa o por producto, algo que el 088 no permitía.

## Últimos datos disponibles (descarga del 2026-12-09)

- TPM: 9 de diciembre de 2026 (12,25 %). Diciembre de 2026 es un mes incompleto: hay que excluirlo de las estimaciones.
- CDT (R10-R13): 4 de diciembre de 2026 (diarias) y semana del 13 de diciembre de 2026 (semanales). Diciembre también está incompleto.
- Tasas activas (R1-R9): semana del 25 de septiembre de 2026, la última publicada por la SFC en datos.gov.co. La serie oficial del Banrep sin plazo llega a octubre de 2026.
- Muestra ampliada utilizable para todas las series: mayo 2002 a septiembre de 2026.

## Cómo reproducir

1. En RStudio, abrir `INVGROUPIAGERA.Rproj`.
2. `source("R/tesis_01_descarga.R")`. Tarda unos 15 minutos la primera vez (el Formato 414 se baja semana a semana y queda guardado; las siguientes corridas solo bajan lo nuevo). Si aparece el error "unable to get local issuer certificate" con el Banrep, ver la nota al inicio del script.
3. `source("R/tesis_02_cdt_historico.R")` (unos 2 minutos; lee 1.580 archivos de Excel).
4. `source("R/tesis_03_limpieza.R")`.

Los crudos (`datos/crudos/tesis_tasas/`) no se suben al repositorio (regla del `.gitignore`: se regeneran con el código).
