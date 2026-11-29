# =============================================================================
# 00-preparar-dados.R
# Coleta, limpeza e agregação dos dados usados no ebook "Saúde e Ambiente no R"
#
# Este script é o "encanamento" do curso: ele baixa o que pode ser baixado,
# lê o que já está em dados/brutos/ e grava os produtos em dados/processados/.
#
# Execução: Rscript R/00-preparar-dados.R  (a partir da raiz do projeto)
# =============================================================================

library(dplyr)
library(tidyr)
library(readr)
library(lubridate)
library(stringr)
library(sf)
library(geobr)
library(jsonlite)
library(httr)
library(purrr)
library(tibble)

dir_brutos <- here::here("dados", "brutos")
dir_proc   <- here::here("dados", "processados")
dir_cache  <- here::here("dados", "brutos", "nasa_power")
dir.create(dir_proc, showWarnings = FALSE, recursive = TRUE)
dir.create(dir_cache, showWarnings = FALSE, recursive = TRUE)

UF <- 33
ANO_INI <- 2015
ANO_FIM <- 2023

# -----------------------------------------------------------------------------
# 1. Municípios do RJ
# -----------------------------------------------------------------------------
municipios <- read_csv(file.path(dir_brutos, "municipios_rj.csv"),
                       col_types = cols(.default = "c")) |>
  mutate(id_municipio = as.character(id_municipio))

# -----------------------------------------------------------------------------
# 2. Malha municipal (geobr) + centroides
# -----------------------------------------------------------------------------
malha_rj <- read_municipality(code_muni = 33, year = 2020, showProgress = FALSE) |>
  select(code_muni, name_muni, abbrev_state, geom) |>
  mutate(id_municipio = as.character(code_muni),
         area_km2 = as.numeric(units::set_units(st_area(geom), "km^2")))

centroides <- malha_rj |>
  st_point_on_surface() |>
  st_coordinates() |>
  as_tibble() |>
  bind_cols(id_municipio = malha_rj$id_municipio)

malha_uf <- read_state(code_state = 33, year = 2020, showProgress = FALSE)
malha_br <- read_country(year = 2020, showProgress = FALSE)
biomas   <- read_biomes(year = 2019, showProgress = FALSE)

saveRDS(malha_rj, file.path(dir_proc, "malha_rj.rds"))
saveRDS(malha_uf, file.path(dir_proc, "malha_uf_rj.rds"))
saveRDS(malha_br, file.path(dir_proc, "malha_brasil.rds"))
saveRDS(biomas,   file.path(dir_proc, "biomas.rds"))

# -----------------------------------------------------------------------------
# 3. Clima: reanálise NASA POWER mensal no centroide de cada município
#    (substitui o BDMEP/INMET no painel municipal; ver capítulo 7)
# -----------------------------------------------------------------------------
baixar_power <- function(id, lon, lat) {
  arq <- file.path(dir_cache, paste0(id, ".csv"))
  if (file.exists(arq)) {
    txt <- paste(readLines(arq, warn = FALSE), collapse = "\n")
  } else {
    url <- sprintf(
      paste0("https://power.larc.nasa.gov/api/temporal/monthly/point?",
             "parameters=T2M,T2M_MAX,T2M_MIN,PRECTOTCORR,RH2M&community=AG",
             "&longitude=%.4f&latitude=%.4f&start=%d&end=%d&format=CSV"),
      lon, lat, ANO_INI, ANO_FIM
    )
    resp <- try(httr::GET(url, httr::timeout(120)), silent = TRUE)
    if (inherits(resp, "try-error") || httr::status_code(resp) != 200) return(NULL)
    txt <- httr::content(resp, as = "text", encoding = "UTF-8")
    writeLines(txt, arq)
    Sys.sleep(0.3)
  }
  linhas <- str_split(txt, "\n")[[1]]
  ini <- which(str_starts(linhas, "PARAMETER"))[1]
  if (is.na(ini)) return(NULL)
  df <- read_csv(paste(linhas[ini:length(linhas)], collapse = "\n"),
                 show_col_types = FALSE, progress = FALSE)
  meses <- c(JAN = 1, FEB = 2, MAR = 3, APR = 4, MAY = 5, JUN = 6,
             JUL = 7, AUG = 8, SEP = 9, OCT = 10, NOV = 11, DEC = 12)
  df |>
    select(PARAMETER, YEAR, any_of(names(meses))) |>
    pivot_longer(-c(PARAMETER, YEAR), names_to = "mes_abrev", values_to = "valor") |>
    mutate(mes = unname(meses[mes_abrev]),
           valor = ifelse(valor <= -900, NA_real_, valor)) |>
    filter(!is.na(mes)) |>
    pivot_wider(names_from = PARAMETER, values_from = valor) |>
    mutate(id_municipio = id,
           ano = YEAR,
           ano_mes = sprintf("%d-%02d", YEAR, mes)) |>
    select(id_municipio, ano, mes, ano_mes, t2m = T2M, t2m_max = T2M_MAX,
           t2m_min = T2M_MIN, precip = PRECTOTCORR, umid = RH2M)
}

clima_mes <- centroides |>
  rename(lon = X, lat = Y) |>
  pmap_dfr(function(id_municipio, lon, lat) {
    baixar_power(id_municipio, lon, lat)
  })

saveRDS(clima_mes, file.path(dir_proc, "clima_municipio_mes.rds"))

# -----------------------------------------------------------------------------
# 4. Focos de queimadas (BDQueimadas/INPE) -> município x mês
# -----------------------------------------------------------------------------
focos <- read_csv(file.path(dir_brutos, "focos_rj.csv"),
                  col_types = cols(.default = "c"), progress = FALSE) |>
  transmute(
    id_foco = id_foco_bdq,
    data = as.Date(data_pas),
    ano = year(data),
    mes = month(data),
    ano_mes = format(data, "%Y-%m"),
    id_municipio = str_pad(id_2, 7, pad = "0"),
    municipio_inpe = municipio,
    bioma,
    satelite,
    latitude = as.numeric(latitude),
    longitude = as.numeric(longitude),
    frp = as.numeric(frp),
    risco_fogo = as.numeric(risco_fogo),
    dias_sem_chuva = as.numeric(numero_dias_sem_chuva)
  )

focos_mes <- focos |>
  summarise(
    n_focos = n(),
    frp_soma = sum(frp, na.rm = TRUE),
    frp_medio = mean(frp, na.rm = TRUE),
    dias_com_foco = n_distinct(data),
    .by = c(id_municipio, ano, mes, ano_mes)
  )

saveRDS(focos, file.path(dir_proc, "focos_rj.rds"))
saveRDS(focos_mes, file.path(dir_proc, "focos_municipio_mes.rds"))

# -----------------------------------------------------------------------------
# 5. Dengue (InfoDengue) -> município x semana e município x mês
# -----------------------------------------------------------------------------
dengue_semana <- read_csv(file.path(dir_brutos, "dengue_rj.csv"),
                          col_types = cols(.default = "c"), progress = FALSE) |>
  transmute(
    id_municipio = str_pad(id_municipio, 7, pad = "0"),
    municipio = municipio_nome,
    data = as.Date(data_iniSE),
    semana_epi = as.integer(SE),
    casos = as.numeric(casos),
    casos_est = as.numeric(casos_est),
    inc100k = as.numeric(p_inc100k),
    nivel_alerta = as.integer(nivel),
    Rt = as.numeric(Rt),
    pop_infodengue = as.numeric(pop),
    temp_med = as.numeric(tempmed),
    umid_med = as.numeric(umidmed)
  ) |>
  arrange(id_municipio, data)

dengue_mes <- dengue_semana |>
  mutate(ano_mes = format(data, "%Y-%m"), ano = year(data), mes = month(data)) |>
  summarise(
    casos = sum(casos, na.rm = TRUE),
    casos_est = sum(casos_est, na.rm = TRUE),
    .by = c(id_municipio, ano, mes, ano_mes)
  )

saveRDS(dengue_semana, file.path(dir_proc, "dengue_municipio_semana.rds"))
saveRDS(dengue_mes, file.path(dir_proc, "dengue_municipio_mes.rds"))

# -----------------------------------------------------------------------------
# 6. População (IBGE/SIDRA 6579) e PIB municipal (SIDRA 5938)
# -----------------------------------------------------------------------------
populacao <- read_csv(file.path(dir_brutos, "populacao_rj.csv"),
                      col_types = cols(.default = "c"), progress = FALSE) |>
  transmute(id_municipio = as.character(id_municipio),
            ano = as.integer(ano),
            populacao = as.numeric(populacao))

pib <- map_dfr(2015:2021, function(a) {
  url <- sprintf(paste0("https://servicodados.ibge.gov.br/api/v3/agregados/5938/",
                        "periodos/%d/variaveis/37?localidades=N6[N3[%d]]"), a, UF)
  d <- try(fromJSON(url, simplifyVector = FALSE), silent = TRUE)
  if (inherits(d, "try-error") || length(d) == 0) return(NULL)
  map_dfr(d[[1]]$resultados[[1]]$series, function(s) {
    tibble(id_municipio = s$localidade$id,
           ano = a,
           pib_mil_reais = as.numeric(s$serie[[1]]))
  })
})
saveRDS(pib, file.path(dir_proc, "pib_municipio_ano.rds"))

# -----------------------------------------------------------------------------
# 7. Óbitos (SIM) agregado municipal
# -----------------------------------------------------------------------------
obitos <- read_csv(file.path(dir_brutos, "obitos_sim_rj.csv"),
                   col_types = cols(.default = "c"), progress = FALSE) |>
  transmute(id_municipio = as.character(id_municipio),
            ano = as.integer(ano),
            obitos = as.numeric(numero_obitos))

# -----------------------------------------------------------------------------
# 8. Estações do INMET
# -----------------------------------------------------------------------------
estacoes <- read_csv(file.path(dir_brutos, "estacoes_inmet.csv"),
                     col_types = cols(.default = "c"), progress = FALSE) |>
  mutate(latitude = as.numeric(latitude), longitude = as.numeric(longitude),
         altitude = as.numeric(altitude),
         data_fundacao = as.Date(data_fundacao)) |>
  filter(!is.na(latitude), !is.na(longitude))

estacoes_sf <- estacoes |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326, remove = FALSE)

saveRDS(estacoes, file.path(dir_proc, "estacoes_inmet.rds"))
saveRDS(estacoes_sf, file.path(dir_proc, "estacoes_inmet_sf.rds"))

# -----------------------------------------------------------------------------
# 9. Painel integrado município x mês
# -----------------------------------------------------------------------------
painel <- expand_grid(
  id_municipio = municipios$id_municipio,
  ano_mes = sprintf("%d-%02d", rep(ANO_INI:ANO_FIM, each = 12), rep(1:12, times = ANO_FIM - ANO_INI + 1))
) |>
  mutate(ano = as.integer(substr(ano_mes, 1, 4)),
         mes = as.integer(substr(ano_mes, 6, 7))) |>
  left_join(municipios, by = "id_municipio") |>
  left_join(clima_mes, by = c("id_municipio", "ano", "mes", "ano_mes")) |>
  left_join(focos_mes, by = c("id_municipio", "ano", "mes", "ano_mes")) |>
  left_join(dengue_mes, by = c("id_municipio", "ano", "mes", "ano_mes")) |>
  left_join(populacao, by = c("id_municipio", "ano")) |>
  left_join(pib, by = c("id_municipio", "ano")) |>
  mutate(
    n_focos = replace_na(n_focos, 0),
    frp_soma = replace_na(frp_soma, 0),
    dias_com_foco = replace_na(dias_com_foco, 0),
    inc_dengue_100k = 1e5 * casos / populacao,
    focos_por_1000km2 = NA_real_
  ) |>
  left_join(st_drop_geometry(malha_rj) |> select(id_municipio, area_km2), by = "id_municipio") |>
  mutate(focos_por_1000km2 = 1000 * n_focos / area_km2)

saveRDS(painel, file.path(dir_proc, "painel_municipio_mes.rds"))
write_csv(painel, file.path(dir_proc, "painel_municipio_mes.csv"))

# -----------------------------------------------------------------------------
# 10. Arquivo de exemplo no formato BDMEP (para o capítulo 7)
#     Valores diários de reanálise reorganizados no layout do INMET.
# -----------------------------------------------------------------------------
est_rj <- estacoes |>
  filter(grepl("RIO DE JANEIRO", estacao, ignore.case = TRUE) | id_municipio == "3304557") |>
  arrange(estacao)

if (nrow(est_rj) > 0) {
  estacao_alvo <- est_rj |> filter(id_estacao == "A602") |> slice(1)
  if (nrow(estacao_alvo) == 0) estacao_alvo <- slice(est_rj, 1)

  url <- sprintf(paste0("https://power.larc.nasa.gov/api/temporal/daily/point?",
                        "parameters=T2M,T2M_MAX,T2M_MIN,PRECTOTCORR,RH2M&community=AG",
                        "&longitude=%.4f&latitude=%.4f&start=20220101&end=20231231&format=CSV"),
                 estacao_alvo$longitude, estacao_alvo$latitude)
  resp <- httr::GET(url, httr::timeout(120))
  txt  <- httr::content(resp, as = "text", encoding = "UTF-8")
  linhas <- str_split(txt, "\n")[[1]]
  ini <- which(str_starts(linhas, "YEAR"))[1]
  diario <- read_csv(paste(linhas[ini:length(linhas)], collapse = "\n"),
                     show_col_types = FALSE, progress = FALSE) |>
    filter(!is.na(YEAR))

	  bdmep <- diario |>
  mutate(
    data  = as.Date(DOY - 1, origin = paste0(YEAR, "-01-01")),
    prec  = round(PRECTOTCORR, 1),
    tmax  = round(T2M_MAX, 1),
    tmin  = round(T2M_MIN, 1),
    tmed  = round(T2M, 1),
    ur    = round(RH2M, 0)
  ) |>
  select(data, prec, tmax, tmin, tmed, ur)

names(bdmep) <- c(
  "DATA (YYYY-MM-DD)",
  "PRECIPITACAO TOTAL, DIARIO (AUT)(mm)",
  "TEMPERATURA MAXIMA, DIARIA (AUT)(\u00b0C)",
  "TEMPERATURA MINIMA, DIARIA (AUT)(\u00b0C)",
  "TEMPERATURA MEDIA, DIARIA (AUT)(\u00b0C)",
  "UMIDADE RELATIVA DO AR, MEDIA DIARIA (AUT)(%)"
)
bdmep$`DATA (YYYY-MM-DD)` <- format(bdmep$`DATA (YYYY-MM-DD)`, "%Y-%m-%d")

set.seed(42)
  idx <- sample(seq_len(nrow(bdmep)), size = round(0.03 * nrow(bdmep)))
  bdmep[idx, 2:6] <- -9999

  # grava no layout BDMEP: separador ";", decimal ","
  linhas_txt <- c(
    paste0("ESTACAO:;", estacao_alvo$estacao, " (", estacao_alvo$id_estacao, ")"),
    paste0("LATITUDE:;", estacao_alvo$latitude),
    paste0("LONGITUDE:;", estacao_alvo$longitude),
    paste0("ALTITUDE:;", estacao_alvo$altitude),
    paste0("FONTE:;arquivo didatico no layout BDMEP/INMET; valores diarios de reanalise NASA POWER")
  )
  con <- file(file.path(dir_brutos, "inmet_A602_exemplo.csv"), open = "wb")
  writeLines(enc2utf8(linhas_txt), con, useBytes = TRUE)
  write.table(bdmep, con, sep = ";", dec = ",", row.names = FALSE,
              col.names = TRUE, qmethod = "double", fileEncoding = "UTF-8")
  close(con)
}

cat("Concluído:", format(Sys.time()), "\n")
cat("Arquivos em", dir_proc, ":\n")
print(list.files(dir_proc))
