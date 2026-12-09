# tesis_01_descarga.R
# Descarga los datos crudos para replicar y ampliar:
#   Sánchez Dávila, Muñoz Henríquez y Gálvez Gamboa (2023). "Impacto de la tasa de
#   referencia de política monetaria en las tasas de interés del sistema financiero:
#   evidencia para Colombia". Lecturas de Economía 100: 135-168.
#   https://doi.org/10.17533/udea.le.n100a353826
#
# Muestra del paper: mensual, mayo 2002 - abril 2023. Este script baja todo lo
# disponible hasta la fecha de corrida (ampliación de la muestra).
#
# Fuentes (consultadas el 2026-12-09):
#  1. Banco de la República, SUAMECA (servicio REST que usa su portal de series):
#     https://suameca.banrep.gov.co/estadisticas-economicas-back/rest/estadisticaEconomicaRestService
#     - TPM diaria (id 59), CDT por plazo diarios desde abr-2008 (ids 17290, 239, 240, 17300)
#       y sus montos (17311, 17332, 17333, 17321), CDT 180 y 360 semanales desde 1993 (67, 68),
#       DTF (65 semanal), colocación mensual por modalidad (15125, 15126, 15128, 15129).
#  2. Superintendencia Financiera (SFC) en datos.gov.co (API SODA):
#     - Formato 088, "Tasas de Interés Activas - Informe Semanal" (yvb2-ppaa),
#       semanal por entidad, 2002-05-03 a 2022-06-24, con desglose por plazo.
#     - Formato 414, "Tasas de interés activas por tipo de crédito - Histórico" (w9zh-vetq),
#       semanal desde 2022-07-01, con desglose por producto y plazo.
#     Para no bajar ~107 millones de filas, la agregación (suma de tasa x monto y suma
#     de monto) se hace en el servidor por fecha, tipo de entidad, modalidad y plazo.
#
# Nota de red: el servidor suameca.banrep.gov.co no envía su certificado intermedio
# (GeoTrust EV RSA CA G2). Windows y la mayoría de navegadores lo completan solos. Si R
# falla con "unable to get local issuer certificate", define GERA_CAINFO con la ruta
# de un archivo PEM que incluya ese intermedio (https://cacerts.digicert.com/GeoTrustEVRSACAG2.crt).
# Nunca desactivar la verificación SSL.
#
# Uso: correr desde la raíz del proyecto (INVGROUPIAGERA.Rproj).

suppressPackageStartupMessages({
  library(httr)
  library(jsonlite)
  library(dplyr)
  library(readr)
})

dir_crudos <- file.path("datos", "crudos", "tesis_tasas")
dir.create(file.path(dir_crudos, "banrep"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(dir_crudos, "sfc"), recursive = TRUE, showWarnings = FALSE)

cainfo <- Sys.getenv("GERA_CAINFO")
cfg_ssl <- if (nzchar(cainfo)) config(cainfo = cainfo) else config()

# --- 1. Banco de la República -----------------------------------------------------

url_banrep <- "https://suameca.banrep.gov.co/estadisticas-economicas-back/rest/estadisticaEconomicaRestService"

series_banrep_lista <- tribble(
  ~id,    ~codigo,            ~descripcion,  # tipo_dato: 1 = dato original; 22 = promedio mensual
  59,     "tpm_diaria",       "Tasa de política monetaria (diaria, % EA)",
  17290,  "cdt30_diaria",     "Tasa CDT a 30 días (diaria, % EA)",
  239,    "cdt180_diaria",    "Tasa CDT a 180 días (diaria, % EA)",
  240,    "cdt360_diaria",    "Tasa CDT a 360 días (diaria, % EA)",
  17300,  "cdtmas360_diaria", "Tasa CDT superiores a 360 días (diaria, % EA)",
  17311,  "cdt30_monto",      "Monto CDT a 30 días (diario)",
  17332,  "cdt180_monto",     "Monto CDT a 180 días (diario)",
  17333,  "cdt360_monto",     "Monto CDT a 360 días (diario)",
  17321,  "cdtmas360_monto",  "Monto CDT superiores a 360 días (diario)",
  67,     "cdt180_semanal",   "Tasa CDT a 180 días (semanal, % EA)",
  68,     "cdt360_semanal",   "Tasa CDT a 360 días (semanal, % EA)",
  65,     "dtf_semanal",      "DTF 90 días (semanal, % EA)",
  15125,  "col_total_mensual",       "Colocación total, promedio mensual de datos semanales (% EA)",
  15126,  "col_consumo_mensual",     "Colocación consumo (mensual, % EA)",
  15128,  "col_ordinario_mensual",   "Colocación comercial ordinario (mensual, % EA)",
  15129,  "col_preferencial_mensual","Colocación comercial preferencial o corporativo (mensual, % EA)"
)
series_banrep <- mutate(series_banrep_lista, tipo_dato = ifelse(grepl("_mensual$", codigo), 22, 1))

baja_banrep <- function(id, codigo, tipo_dato = 1) {
  url <- paste0(url_banrep, "/consultaInformacionSerieXTipoDato?idSerie=", id,
                "&tipoDato=", tipo_dato, "&cantDatos=100000")
  r <- RETRY("GET", url, cfg_ssl, timeout(120), times = 4, pause_base = 5)
  stop_for_status(r)
  txt <- content(r, as = "text", encoding = "UTF-8")
  writeBin(content(r, as = "raw"), file.path(dir_crudos, "banrep", paste0(id, "_", codigo, ".json")))
  x <- fromJSON(txt, simplifyVector = FALSE)[[1]]
  if (length(x$data) == 0) stop("La serie ", id, " no trajo datos (revisar tipoDato)")
  datos <- do.call(rbind, lapply(x$data, function(p) data.frame(t_ms = p[[1]], valor = p[[2]])))
  tibble(
    id_serie = id, codigo = codigo, nombre = x$nombre, unidad = x$unidad,
    periodicidad = x$descripcionPeriodicidad,
    # Las fechas vienen en milisegundos UNIX a medianoche de Bogotá (UTC-5)
    fecha = as.Date(as.POSIXct(datos$t_ms / 1000, origin = "1970-01-01", tz = "America/Bogota")),
    valor = as.numeric(datos$valor)
  )
}

archivo_banrep <- file.path(dir_crudos, "banrep", "banrep_series_largo.csv")
banrep <- bind_rows(lapply(seq_len(nrow(series_banrep)), function(i) {
  message("Banrep serie ", series_banrep$id[i], " (", series_banrep$codigo[i], ")")
  baja_banrep(series_banrep$id[i], series_banrep$codigo[i], series_banrep$tipo_dato[i])
}))
write_csv(banrep, file.path(dir_crudos, "banrep", "banrep_series_largo.csv"))

# --- 2. Superintendencia Financiera (datos.gov.co, API SODA) ------------------------

soda <- function(recurso, select, where, group) {
  r <- RETRY("GET", paste0("https://www.datos.gov.co/resource/", recurso, ".csv"),
             query = list(`$select` = select, `$where` = where, `$group` = group,
                          `$limit` = "500000"),
             timeout(600), times = 4, pause_base = 10, terminate_on = c(400, 404))
  stop_for_status(r)
  read_csv(content(r, as = "text", encoding = "UTF-8"), show_col_types = FALSE,
           col_types = cols(.default = col_character()))
}

# 2a. Formato 088 (2002-05 a 2022-06): consumo (unidad 9) y comerciales (unidad 11)
archivo_f088 <- file.path(dir_crudos, "sfc", "f088_activas_agregado_semanal.csv")
f088 <- if (file.exists(archivo_f088)) read_csv(archivo_f088, col_types = cols(.default = col_character())) else bind_rows(lapply(2002:2022, function(a) {
  message("SFC Formato 088, año ", a)
  soda("yvb2-ppaa",
       select = paste("fechacorte, tipoentidad, unidad_de_captura, nombre, tipo, subcuenta, nombre_sub,",
                      "sum(tasaefectivaanual * montos) as tasa_x_monto, sum(montos) as monto,",
                      "sum(num_creditos_desembolsados) as num_creditos, count(*) as n_entidades"),
       where = paste0("unidad_de_captura in (9, 11) AND fechacorte between '", a,
                      "-01-01' and '", a, "-12-31' AND montos > 0"),
       group = "fechacorte, tipoentidad, unidad_de_captura, nombre, tipo, subcuenta, nombre_sub")
}))
write_csv(f088, file.path(dir_crudos, "sfc", "f088_activas_agregado_semanal.csv"))

# 2b. Formato 414 (2022-07 en adelante), por ventanas de 7 días para no exceder el
# tiempo del servidor. Cada ventana se guarda aparte y no se vuelve a bajar si ya
# existe (la descarga se puede retomar). Para actualizar, borrar las ventanas recientes.
dir_f414 <- file.path(dir_crudos, "sfc", "f414_ventanas")
dir.create(dir_f414, showWarnings = FALSE)
inicios <- seq(as.Date("2022-07-01"), Sys.Date(), by = "7 days")
for (i in seq_along(inicios)) {
  ini <- inicios[i]; fin <- ini + 6
  archivo <- file.path(dir_f414, paste0(ini, ".csv"))
  if (file.exists(archivo) && fin < Sys.Date() - 30) next
  message("SFC Formato 414, semana desde ", ini)
  x <- tryCatch(soda("w9zh-vetq",
       select = paste("fecha_corte, tipo_entidad, tipo_de_cr_dito, producto_de_cr_dito, plazo_de_cr_dito,",
                      "sum(tasa_efectiva_promedio * montos_desembolsados) as tasa_x_monto,",
                      "sum(montos_desembolsados) as monto, sum(numero_de_creditos) as num_creditos,",
                      "count(*) as n_filas"),
       where = paste0("fecha_corte between '", ini, "' and '", fin, "' AND ",
                      "tipo_de_cr_dito in ('Comercial ordinario', 'Comercial preferencial o corporativo', 'Consumo')",
                      " AND montos_desembolsados > 0"),
       group = "fecha_corte, tipo_entidad, tipo_de_cr_dito, producto_de_cr_dito, plazo_de_cr_dito"),
       error = function(e) { warning("Falló la semana ", ini, ": ", conditionMessage(e)); NULL })
  if (!is.null(x)) write_csv(x, archivo)
}
f414 <- bind_rows(lapply(list.files(dir_f414, full.names = TRUE), read_csv,
                         col_types = cols(.default = col_character())))
write_csv(f414, file.path(dir_crudos, "sfc", "f414_activas_agregado_semanal.csv"))

writeLines(c(paste("Descarga:", format(Sys.time(), "%Y-%m-%d %H:%M %Z")),
             paste("Filas Banrep:", nrow(banrep)),
             paste("Filas F088:", nrow(f088)),
             paste("Filas F414:", nrow(f414))),
           file.path(dir_crudos, "LEEME_descarga.txt"))
message("Listo.")
