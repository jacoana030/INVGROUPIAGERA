# tesis_02_cdt_historico.R
# Completa R10 (CDT a 30 días) y R13 (CDT a más de 360 días) para mayo 2002 - marzo 2008,
# periodo en el que el Banco de la República no publica esas series.
#
# Fuente: Superintendencia Financiera, "Datos históricos - Tasas de interés de captación
# e indicadores de liquidez" (reporte diario de tasas de captación, Formato 441 y, en
# ene-mar 2008, Formato 133), consultada el 2026-12-09:
# https://www.superfinanciera.gov.co/publicaciones/10115113/datos-historicos-tasas-de-interes-de-captacion-e-indicadores-de-liquidez/
#
# Los archivos traen la tasa efectiva anual de cada entidad por día y plazo, SIN montos.
# Por eso la tasa del sistema se calcula como promedio simple de las entidades que
# reportaron (tasa > 0) cada día, y luego promedio de los días del mes. Desde abril de
# 2008 la base usa la serie del Banrep (ponderada por monto). El año 2008 se baja también
# para comparar ambos métodos en el traslape (abr-dic 2008).
#
# Salida: datos/procesados/tesis_cdt_historico_mensual.csv

suppressPackageStartupMessages({
  library(httr)
  library(readxl)
  library(dplyr)
  library(readr)
})

dir_cap <- file.path("datos", "crudos", "tesis_tasas", "sfc_captacion")
dir.create(dir_cap, recursive = TRUE, showWarnings = FALSE)

archivos <- tibble::tribble(
  ~id_archivo, ~periodo,
  3033,  "2002-05 a 2003-06 (consolidado por tipo de entidad)",
  3031,  "2002-10 a 2002-12",
  3030,  "2003",
  3029,  "2004",
  3028,  "2005",
  3027,  "2006",
  30129, "2007",
  32041, "2008-01 a 2008-03 (Formato 133)",
  30130, "2008"
)

url_sfc <- "https://www.superfinanciera.gov.co/loader.php?lServicio=Tools2&lTipo=descargas&lFuncion=descargar&idFile="
for (id in archivos$id_archivo) {
  zip <- file.path(dir_cap, paste0(id, ".zip"))
  if (!file.exists(zip)) {
    message("Bajando archivo SFC ", id)
    r <- RETRY("GET", paste0(url_sfc, id), write_disk(zip, overwrite = TRUE), timeout(300), times = 4)
    stop_for_status(r)
  }
  unzip(zip, exdir = file.path(dir_cap, id), overwrite = TRUE)
}

# Sin tildes, para comparar textos igual en cualquier configuración regional
norm <- function(x) {
  x <- iconv(as.character(x), "UTF-8", "UTF-8", sub = " ")
  de <- c("\u00e1", "\u00e9", "\u00ed", "\u00f3", "\u00fa", "\u00f1", "\u00c1", "\u00c9", "\u00cd", "\u00d3", "\u00da", "\u00d1")
  a  <- c("a", "e", "i", "o", "u", "n", "A", "E", "I", "O", "U", "N")
  for (k in seq_along(de)) x <- gsub(enc2utf8(de[k]), a[k], x, fixed = TRUE, useBytes = TRUE)
  toupper(trimws(gsub("[[:space:]]+", " ", x, useBytes = TRUE)))
}

meses <- c(enero = 1, febrero = 2, marzo = 3, abril = 4, mayo = 5, junio = 6, julio = 7,
           agosto = 8, septiembre = 9, setiembre = 9, octubre = 10, noviembre = 11, diciembre = 12)

fecha_de_nombre <- function(f) {
  b <- tolower(basename(f))
  m <- regmatches(b, regexec("([a-z]+)([0-9]{2})([0-9]{4})", b))[[1]]
  if (length(m) < 4 || is.na(meses[m[2]])) return(as.Date(NA))
  as.Date(sprintf("%s-%02d-%s", m[4], meses[m[2]], m[3]))
}

# Lee un reporte diario: busca la fila de encabezados y las columnas "30 DIAS" y
# "SUPERIOR A 360" (desde mayo de 2006 el formato cambia a "A 30 DIAS" y
# "SUPERIORES A 360 DIAS"; se toma la primera coincidencia, que es la de CDT y no la de CDAT), y devuelve las tasas de todas las entidades (> 0).
lee_diario <- function(f) {
  x <- tryCatch(suppressMessages(read_excel(f, sheet = 1, col_names = FALSE, .name_repair = "minimal")),
                error = function(e) NULL)
  if (is.null(x)) return(NULL)
  m <- as.matrix(x); m[] <- norm(m)
  fila <- which(apply(m, 1, function(r) any(grepl("^(A )?30 DIAS", r))))[1]
  if (is.na(fila)) return(NULL)
  c30  <- which(grepl("^(A )?30 DIAS", m[fila, ]))[1]
  c360 <- which(grepl("SUPERIOR(ES)? A 360", m[fila, ]))[1]
  datos <- x[(fila + 1):nrow(x), , drop = FALSE]
  nombres <- apply(m[(fila + 1):nrow(m), 1:min(3, ncol(m)), drop = FALSE], 1, paste, collapse = " ")
  # Fuera filas de promedios o totales, si las hubiera
  ok <- !grepl("PROMEDIO|TOTAL|PONDERAD", nombres)
  val <- function(col) suppressWarnings(as.numeric(unlist(datos[ok, col])))
  bind_rows(
    tibble(plazo = "cdt30", tasa = val(c30)),
    tibble(plazo = "cdtmas360", tasa = if (is.na(c360)) numeric(0) else val(c360))
  ) |>
    filter(!is.na(tasa), tasa > 0, tasa < 100) |>
    mutate(fecha = fecha_de_nombre(f), archivo = basename(f))
}

diarios <- list.files(dir_cap, pattern = "^tasasdiarias.*\\.xls$", recursive = TRUE,
                      full.names = TRUE, ignore.case = TRUE)
message("Leyendo ", length(diarios), " reportes diarios")
por_entidad <- bind_rows(lapply(diarios, lee_diario)) |> filter(!is.na(fecha)) |>
  distinct(fecha, plazo, tasa, archivo, .keep_all = TRUE)

diario <- por_entidad |>
  group_by(fecha, plazo) |>
  summarise(tasa = mean(tasa), n_entidades = n(), .groups = "drop")

# Mayo-septiembre 2002: solo existe el consolidado diario por tipo de entidad (tbs1.xls).
# Se promedian los tipos de entidad que reportaron cada día.
tbs <- file.path(dir_cap, "3033", "tbs1.xls")
consolidado <- bind_rows(lapply(excel_sheets(tbs), function(h) {
  x <- suppressMessages(read_excel(tbs, sheet = h, col_names = FALSE, .name_repair = "minimal"))
  m <- as.matrix(x); m[] <- norm(m)
  fila <- which(apply(m, 1, function(r) any(grepl("^(A )?30 DIAS", r))))[1]
  if (is.na(fila)) return(NULL)
  c30 <- which(grepl("^(A )?30 DIAS", m[fila, ]))[1]
  c360 <- which(grepl("SUPERIOR(ES)? A 360", m[fila, ]))[1]
  d <- x[(fila + 2):nrow(x), ]
  f <- as.Date(suppressWarnings(as.numeric(unlist(d[, 1]))), origin = "1899-12-30")
  bind_rows(tibble(fecha = f, plazo = "cdt30", tasa = suppressWarnings(as.numeric(unlist(d[, c30])))),
            tibble(fecha = f, plazo = "cdtmas360", tasa = suppressWarnings(as.numeric(unlist(d[, c360]))))) |>
    mutate(tipo_entidad = h)
})) |>
  filter(!is.na(fecha), !is.na(tasa), tasa > 0, tasa < 100, !grepl("MOVIL", tipo_entidad))

diario_2002 <- consolidado |>
  filter(fecha < min(diario$fecha)) |>
  group_by(fecha, plazo) |>
  summarise(tasa = mean(tasa), n_entidades = n(), .groups = "drop")

historico <- bind_rows(diario_2002 |> mutate(metodo = "consolidado por tipo de entidad"),
                       diario |> mutate(metodo = "promedio simple de entidades")) |>
  mutate(mes = as.Date(format(fecha, "%Y-%m-01"))) |>
  group_by(fecha = mes, plazo, metodo) |>
  summarise(tasa = mean(tasa), dias = n(), entidades_prom = mean(n_entidades), .groups = "drop") |>
  arrange(plazo, fecha)

write_csv(historico, file.path("datos", "procesados", "tesis_cdt_historico_mensual.csv"))
message("Listo: ", nrow(historico), " filas")
