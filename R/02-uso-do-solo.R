# -----------------------------------------------------------------------------
# Indicadores municipais de uso do solo a partir do IBGE (PAM e PPM)
#   PAM 1612 - Área plantada das lavouras temporárias (hectares)
#   PAM 1613 - Área plantada das lavouras permanentes (hectares)
#   PPM 3939 - Efetivo de rebanhos (bovinos, cabeças)
# Saída: dados/processados/uso_solo_municipio.rds
# -----------------------------------------------------------------------------
suppressPackageStartupMessages({
  library(httr); library(jsonlite); library(dplyr); library(tidyr); library(readr); library(sf)
})

dir_proc <- here::here("dados", "processados")
anos <- 2015:2022

baixar_agregado <- function(agregado, variavel, periodos, classificacao = NULL) {
  url <- sprintf(
    "https://servicodados.ibge.gov.br/api/v3/agregados/%s/periodos/%s/variaveis/%s?localidades=N6%%5BN3%%5B33%%5D%%5D%s",
    agregado, periodos, variavel,
    if (is.null(classificacao)) "" else paste0("&classificacao=", classificacao)
  )
  resp <- httr::GET(url, httr::timeout(180))
  if (httr::status_code(resp) != 200) {
    Sys.sleep(5)
    resp <- httr::GET(url, httr::timeout(180))
  }
  if (httr::status_code(resp) != 200) {
    message("Falha em: ", url, " (HTTP ", httr::status_code(resp), ")")
    stop("Download falhou")
  }
  js <- jsonlite::fromJSON(httr::content(resp, as = "text", encoding = "UTF-8"),
                           simplifyVector = FALSE)
  res <- js[[1]]$resultados[[1]]$series
  purrr::map_dfr(res, function(s) {
    tibble(
      id_municipio = s$localidade$id,
      municipio    = s$localidade$nome,
      ano          = as.integer(names(s$serie)),
      valor        = suppressWarnings(as.numeric(unlist(s$serie)))
    )
  })
}

temp <- baixar_agregado("1612", "109", sprintf("%d-%d", min(anos), max(anos)))
perm <- baixar_agregado("1613", "216", sprintf("%d-%d", min(anos), max(anos)))
bov  <- baixar_agregado("3939", "105", sprintf("%d-%d", min(anos), max(anos)), classificacao = "79[2670]")

uso <- temp |>
  rename(area_temp_ha = valor) |>
  full_join(perm |> rename(area_perm_ha = valor) |> select(-municipio),
            by = c("id_municipio", "ano")) |>
  full_join(bov |> rename(rebanho_bovino = valor) |> select(-municipio),
            by = c("id_municipio", "ano")) |>
  mutate(across(c(area_temp_ha, area_perm_ha, rebanho_bovino), ~ tidyr::replace_na(.x, 0)),
         area_agricola_ha = area_temp_ha + area_perm_ha)

malha <- readRDS(file.path(dir_proc, "malha_rj.rds"))
area <- malha |>
  mutate(area_km2 = as.numeric(st_area(malha)) / 1e6) |>
  st_drop_geometry() |>
  select(id_municipio, area_km2)

uso <- uso |>
  left_join(area, by = "id_municipio") |>
  mutate(
    pct_area_agricola = 100 * area_agricola_ha / 100 / area_km2,  # ha -> km2
    bovinos_km2       = rebanho_bovino / area_km2
  ) |>
  filter(!is.na(area_km2)) |>
  arrange(id_municipio, ano)

saveRDS(uso, file.path(dir_proc, "uso_solo_municipio.rds"))
readr::write_csv(uso, file.path(dir_proc, "uso_solo_municipio.csv"))

cat("OK - uso do solo:", nrow(uso), "linhas,", n_distinct(uso$id_municipio), "municípios\n")
print(summary(uso$pct_area_agricola))
