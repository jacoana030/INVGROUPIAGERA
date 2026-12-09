# tesis_03_limpieza.R
# Construye la base mensual del modelo (TPM y R1-R13 de la Tabla 1 del paper) a partir
# de los crudos de tesis_01_descarga.R, y compara la muestra original (may-2002 a
# abr-2023) con las estadísticas descriptivas de la Tabla 2 del paper.
#
# Salidas:
#   datos/procesados/tesis_tasas_mensual.csv      base mensual (muestra completa)
#   resultados/tesis_validacion_tabla2.csv        réplica de la Tabla 2 vs. paper
#
# Reglas de construcción (ver datos/procesados/diccionario_tesis_tasas.md):
#   - Tasas activas: promedio ponderado por monto desembolsado de bancos, compañías de
#     financiamiento y cooperativas financieras, en todas las semanas del mes
#     (Formato 088 hasta jun-2022, Formato 414 desde jul-2022).
#   - Plazos: corto = 31 días a 1 año; mediano = más de 1 y hasta 3 años; largo = más de 3 años.
#   - Pasivas: CDT por plazo del Banco de la República; R10 y R13 se empalman con el
#     histórico de la SFC antes de 2008-04 (R/tesis_02_cdt_historico.R).

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(tidyr)
})

dir_crudos <- file.path("datos", "crudos", "tesis_tasas")
dir.create(file.path("datos", "procesados"), showWarnings = FALSE, recursive = TRUE)
dir.create("resultados", showWarnings = FALSE)

mes <- function(f) as.Date(format(as.Date(f), "%Y-%m-01"))
num <- function(x) as.numeric(x)

# --- Tasas activas, Formato 088 (2002-05 a 2022-06) ---------------------------------

f088 <- read_csv(file.path(dir_crudos, "sfc", "f088_activas_agregado_semanal.csv"),
                 col_types = cols(.default = col_character())) |>
  # Entidades: bancos (1), compañías de financiamiento (4) y cooperativas financieras (32).
  # Fuera instituciones oficiales especiales (22), que son 0,2 % del monto.
  filter(tipoentidad %in% c("1", "4", "32")) |>
  mutate(unidad = num(unidad_de_captura), sub = num(subcuenta),
         tipo = toupper(trimws(tipo)),
         variable = case_when(
           unidad == 11 & grepl("PREFERENCIAL", tipo) & sub == 50        ~ "r1",
           unidad == 11 & grepl("ORDINARIO", tipo)    & sub == 10        ~ "r2",
           unidad == 9                                 & sub == 10        ~ "r3",
           unidad == 11 & grepl("PREFERENCIAL", tipo) & sub == 60        ~ "r4",
           unidad == 11 & grepl("PREFERENCIAL", tipo) & sub %in% c(70, 80) ~ "r5",
           unidad == 11 & grepl("ORDINARIO", tipo)    & sub == 20        ~ "r6",
           unidad == 11 & grepl("ORDINARIO", tipo)    & sub %in% c(30, 40) ~ "r7",
           unidad == 9                                 & sub == 20        ~ "r8",
           unidad == 9                                 & sub %in% c(30, 40) ~ "r9",
           TRUE ~ NA_character_)) |>
  filter(!is.na(variable)) |>
  transmute(fecha = mes(fechacorte), variable, tm = num(tasa_x_monto), m = num(monto),
            fuente = "SFC F088")

# --- Tasas activas, Formato 414 (2022-07 en adelante) -------------------------------

# Los textos del F414 traen tildes; se comparan sin tildes para que el script funcione
# igual en cualquier configuración regional (Windows, Mac, Linux).
norm <- function(x) {
  x <- enc2utf8(as.character(x))
  de <- c("\u00e1", "\u00e9", "\u00ed", "\u00f3", "\u00fa", "\u00f1", "\u00c1", "\u00c9", "\u00cd", "\u00d3", "\u00da", "\u00d1")
  a  <- c("a", "e", "i", "o", "u", "n", "A", "E", "I", "O", "U", "N")
  for (k in seq_along(de)) x <- gsub(enc2utf8(de[k]), a[k], x, fixed = TRUE, useBytes = TRUE)
  gsub("[^a-z0-9 ]", "", tolower(x))
}
# Corto plazo = de 31 días a 1 año, como en el F088 (el Banrep tampoco incluye el tramo de
# 1-30 días en su serie de comercial ordinario). "hasta 30 dias" queda fuera a propósito.
plazo_corto  <- c("mas de 30 dias y hasta 1 ano", "entre 31 dias y 1 ano",
                  "hasta 6 meses", "mas de 6 meses y hasta 1 ano")
plazo_fuera  <- c("hasta 30 dias")
plazo_medio  <- c("mas de 1 ano y hasta 3 anos", "mas de 1 ano y hasta 2 anos",
                  "mas de 2 anos y hasta 3 anos")
plazo_largo  <- c("mas de 3 anos y hasta 5 anos", "mas de 3 anos y hasta 4 anos",
                  "mas de 4 anos y hasta 6 anos", "mas de 5 anos y hasta 7 anos",
                  "mas de 6 anos", "a mas de 7 anos", "mas de 7 anos y hasta 10 anos",
                  "mas de 10 anos")

f414 <- read_csv(file.path(dir_crudos, "sfc", "f414_activas_agregado_semanal.csv"),
                 col_types = cols(.default = col_character())) |>
  # Mismas entidades que en el F088 (1, 4, 32): fuera corporaciones financieras (2), que
  # no reportaban F088, e instituciones oficiales especiales (22).
  # Fuera tarjetas de crédito (en el F088 eran "otras modalidades de crédito") y los
  # sobregiros de las modalidades comerciales. Con esta selección la tasa por modalidad
  # (todos los plazos) queda a menos de 0,3 pp de la serie oficial del Banrep (2022-07 a 2026-09).
  filter(tipo_entidad %in% c("1", "4", "32"),
         !grepl("tarjeta", producto_de_cr_dito, ignore.case = TRUE),
         !(tipo_de_cr_dito != "Consumo" & grepl("sobregiro", producto_de_cr_dito, ignore.case = TRUE))) |>
  mutate(p = norm(plazo_de_cr_dito),
         plazo = case_when(p %in% plazo_corto ~ "corto",
                           p %in% plazo_medio ~ "medio",
                           p %in% plazo_largo ~ "largo"),
         modalidad = case_when(tipo_de_cr_dito == "Comercial preferencial o corporativo" ~ "corp",
                               tipo_de_cr_dito == "Comercial ordinario" ~ "ord",
                               tipo_de_cr_dito == "Consumo" ~ "cons"),
         variable = c(corp_corto = "r1", ord_corto = "r2", cons_corto = "r3",
                      corp_medio = "r4", corp_largo = "r5", ord_medio = "r6",
                      ord_largo = "r7", cons_medio = "r8", cons_largo = "r9")[paste(modalidad, plazo, sep = "_")]) |>
  filter(!is.na(variable)) |>
  transmute(fecha = mes(fecha_corte), variable, tm = num(tasa_x_monto), m = num(monto),
            fuente = "SFC F414")

sin_plazo <- read_csv(file.path(dir_crudos, "sfc", "f414_activas_agregado_semanal.csv"),
                      col_types = cols(.default = col_character())) |>
  filter(!grepl("tarjeta", producto_de_cr_dito, ignore.case = TRUE),
         !(norm(plazo_de_cr_dito) %in% c(plazo_corto, plazo_medio, plazo_largo, plazo_fuera)),
         !grepl("^consumos|avances", norm(plazo_de_cr_dito))) |>
  distinct(plazo_de_cr_dito)
if (nrow(sin_plazo) > 0) {
  warning("Plazos del F414 sin clasificar (revisar): ", paste(sin_plazo$plazo_de_cr_dito, collapse = "; "))
}

activas <- bind_rows(f088, f414) |>
  group_by(fecha, variable, fuente) |>
  summarise(valor = sum(tm, na.rm = TRUE) / sum(m, na.rm = TRUE), .groups = "drop")

# --- Banco de la República: TPM y CDT ----------------------------------------------

br <- read_csv(file.path(dir_crudos, "banrep", "banrep_series_largo.csv"),
               show_col_types = FALSE) |>
  mutate(fecha_mes = mes(fecha))

tpm <- br |> filter(codigo == "tpm_diaria") |> arrange(fecha) |>
  group_by(fecha = fecha_mes) |>
  summarise(tipm = mean(valor), tipm_fin_mes = last(valor), .groups = "drop")

# CDT diarios (desde abr-2008) ponderados por monto
cdt_diario <- br |>
  filter(grepl("^cdt.*_(diaria|monto)$", codigo)) |>
  mutate(plazo = sub("_(diaria|monto)$", "", codigo),
         tipo = ifelse(grepl("_monto$", codigo), "monto", "tasa")) |>
  select(fecha, fecha_mes, plazo, tipo, valor) |>
  pivot_wider(names_from = tipo, values_from = valor) |>
  filter(!is.na(tasa)) |>
  group_by(fecha = fecha_mes, plazo) |>
  summarise(valor = if (all(is.na(monto)) || sum(monto, na.rm = TRUE) == 0) mean(tasa)
                    else sum(tasa * monto, na.rm = TRUE) / sum(monto[!is.na(tasa)], na.rm = TRUE),
            .groups = "drop") |>
  mutate(variable = c(cdt30 = "r10", cdt180 = "r11", cdt360 = "r12", cdtmas360 = "r13")[plazo],
         fuente = "Banrep CDT diario (ponderado por monto)") |>
  select(fecha, variable, valor, fuente)

# CDT a 30 días y a más de 360 días antes de abril de 2008: histórico diario de la SFC
# (R/tesis_02_cdt_historico.R), promedio simple de entidades porque no trae montos.
cdt_hist <- read_csv(file.path("datos", "procesados", "tesis_cdt_historico_mensual.csv"),
                     show_col_types = FALSE) |>
  filter(fecha < as.Date("2008-04-01")) |>
  transmute(fecha, variable = c(cdt30 = "r10_sfc", cdtmas360 = "r13_sfc")[plazo], valor = tasa,
            fuente = "SFC histórico diario (promedio simple)")

# CDT 180 y 360 semanales (desde 1993): cubren 2002-2008
cdt_semanal <- br |>
  filter(codigo %in% c("cdt180_semanal", "cdt360_semanal")) |>
  group_by(fecha = fecha_mes, codigo) |>
  summarise(valor = mean(valor), .groups = "drop") |>
  mutate(variable = ifelse(codigo == "cdt180_semanal", "r11_sem", "r12_sem"),
         fuente = "Banrep CDT semanal") |>
  select(fecha, variable, valor, fuente)

# Serie oficial mensual del Banrep por modalidad (sin plazo), para control
br_mensual <- br |>
  filter(codigo %in% c("col_preferencial_mensual", "col_ordinario_mensual", "col_consumo_mensual", "dtf_mensual")) |>
  transmute(fecha = fecha_mes, variable = sub("_mensual$", "", codigo), valor, fuente = "Banrep mensual")

# --- Base final ----------------------------------------------------------------------

largo <- bind_rows(activas, cdt_diario, cdt_hist, cdt_semanal, br_mensual)

base <- largo |>
  select(fecha, variable, valor) |>
  pivot_wider(names_from = variable, values_from = valor) |>
  full_join(tpm, by = "fecha") |>
  # R11 y R12: serie semanal (cobertura completa); las diarias quedan como control
  rename(r11_diaria = r11, r12_diaria = r12, r10_banrep = r10, r13_banrep = r13) |>
  # R10 y R13: empalme. SFC (promedio simple) hasta 2008-03 y Banrep (ponderado) desde 2008-04
  mutate(r10 = ifelse(fecha < as.Date("2008-04-01"), r10_sfc, r10_banrep),
         r13 = ifelse(fecha < as.Date("2008-04-01"), r13_sfc, r13_banrep),
         fuente_r10_r13 = ifelse(fecha < as.Date("2008-04-01"), "SFC promedio simple", "Banrep ponderado"),
         r11 = r11_sem, r12 = r12_sem,
         fuente_activas = ifelse(fecha < as.Date("2022-07-01"), "SFC F088", "SFC F414")) |>
  filter(fecha >= as.Date("2002-05-01")) |>
  arrange(fecha) |>
  select(fecha, tipm, tipm_fin_mes, num_range("r", 1:13), r10_banrep, r13_banrep, r11_diaria, r12_diaria,
         starts_with("col_"), any_of("dtf"), fuente_activas, fuente_r10_r13)

write_csv(base, file.path("datos", "procesados", "tesis_tasas_mensual.csv"), na = "")

# --- Validación contra la Tabla 2 del paper (may-2002 a abr-2023) -----------------------

tabla2 <- tribble(
  ~variable, ~nombre,                            ~media_p, ~de_p, ~min_p, ~max_p, ~corr_p,
  "r1",  "Corporativo hasta 360 días",            9.27, 2.89,  4.31, 18.86, 0.9704,
  "r2",  "Comercial hasta 360 días",             12.57, 3.15,  6.42, 21.17, 0.9065,
  "r3",  "Consumo hasta 360 días",               22.26, 3.16, 13.31, 35.11, 0.7216,
  "r4",  "Corporativo entre 360-1095 días",       9.92, 3.12,  3.81, 21.04, 0.9280,
  "r5",  "Corporativo mayor a 1096 días",        10.14, 3.26,  3.68, 20.69, 0.9225,
  "r6",  "Comercial entre 360-1095 días",        13.85, 3.76,  6.83, 22.15, 0.8755,
  "r7",  "Comercial mayor a 1096 días",          13.74, 3.36,  6.40, 21.92, 0.8821,
  "r8",  "Consumo entre 360-1095 días",          23.37, 3.63, 16.47, 34.85, 0.7938,
  "r9",  "Consumo mayor a 1096 días",            20.96, 3.84, 16.03, 34.56, 0.8086,
  "r10", "Depósitos a plazo hasta 30 días",       2.95, 2.15,  0.43, 11.84, 0.8260,
  "r11", "Depósitos a plazo hasta 180 días",      6.14, 2.40,  2.05, 16.15, 0.9250,
  "r12", "Depósitos a plazo hasta 360 días",      6.45, 2.49,  2.38, 17.65, 0.8613,
  "r13", "Depósitos a plazo mayor 360 días",      7.38, 2.78,  2.75, 18.13, 0.9034,
  "tipm","Tasa de referencia del BANREP",         5.51, 2.34,  1.75, 13.00, 1.0000,
  "tipm_fin_mes","TPM fin de mes (alternativa)",  5.51, 2.34,  1.75, 13.00, 1.0000
)

muestra <- base |> filter(fecha >= as.Date("2002-05-01"), fecha <= as.Date("2023-04-01"))

validacion <- tabla2 |>
  rowwise() |>
  mutate(
    n_obs   = sum(!is.na(muestra[[variable]])),
    media   = round(mean(muestra[[variable]], na.rm = TRUE), 2),
    de      = round(sd(muestra[[variable]], na.rm = TRUE), 2),
    min     = round(min(muestra[[variable]], na.rm = TRUE), 2),
    max     = round(max(muestra[[variable]], na.rm = TRUE), 2),
    corr    = round(cor(muestra[[variable]], muestra$tipm, use = "complete.obs"), 4),
    dif_media = round(media - media_p, 2)
  ) |>
  ungroup()

write_csv(validacion, file.path("resultados", "tesis_validacion_tabla2.csv"))
print(validacion |> select(variable, n_obs, media, media_p, de, de_p, min, min_p, max, max_p, corr, corr_p), n = 20, width = 200)

cat("\nÚltimo dato por variable:\n")
print(base |> pivot_longer(c(tipm, num_range("r", 1:13)), names_to = "variable") |>
        filter(!is.na(value)) |> group_by(variable) |>
        summarise(desde = min(fecha), hasta = max(fecha), n = n()), n = 20)
