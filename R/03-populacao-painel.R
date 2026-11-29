# -----------------------------------------------------------------------------
# Completa a série populacional municipal (2015-2023) e atualiza o painel.
#   2015-2021: estimativas IBGE (SIDRA 6579, variável 9324)
#   2022:      Censo Demográfico 2022 (SIDRA 4714, variável 93)
#   2023:      mantida a população de 2022 (sem estimativa oficial na coleta)
# -----------------------------------------------------------------------------
suppressPackageStartupMessages({
  library(httr); library(jsonlite); library(dplyr); library(readr); library(tidyr)
})

baixar_pop <- function(agregado, variavel, periodo) {
  url <- sprintf(
    "https://servicodados.ibge.gov.br/api/v3/agregados/%s/periodos/%s/variaveis/%s?localidades=N6%%5BN3%%5B33%%5D%%5D",
    agregado, periodo, variavel)
  js <- jsonlite::fromJSON(httr::content(httr::GET(url, httr::timeout(120)),
                                         as = "text", encoding = "UTF-8"),
                           simplifyVector = FALSE)
  purrr::map_dfr(js[[1]]$resultados[[1]]$series, function(s) {
    tibble(ano = as.integer(names(s$serie)),
           id_municipio = s$localidade$id,
           populacao = as.numeric(unlist(s$serie)))
  })
}

est <- baixar_pop("6579", "9324", "2015-2021")
censo <- baixar_pop("4714", "93", "2022")

pop <- bind_rows(est, censo) |>
  bind_rows(censo |> mutate(ano = 2023L)) |>
  arrange(ano, id_municipio)

write_csv(pop, here::here("dados", "brutos", "populacao_rj.csv"))

# --- atualiza o painel -------------------------------------------------------
painel <- readRDS(here::here("dados", "processados", "painel_municipio_mes.rds")) |>
  select(-any_of(c("populacao", "inc_dengue_100k", "focos_por_1000km2"))) |>
  left_join(pop, by = c("id_municipio", "ano")) |>
  mutate(
    inc_dengue_100k   = 1e5 * casos / populacao,
    focos_por_1000km2 = 1000 * n_focos / area_km2
  )

saveRDS(painel, here::here("dados", "processados", "painel_municipio_mes.rds"))
write_csv(painel, here::here("dados", "processados", "painel_municipio_mes.csv"))

cat("OK - população:", nrow(pop), "linhas |", n_distinct(pop$id_municipio), "municípios\n")
cat("Painel sem população:", sum(is.na(painel$populacao)), "linhas\n")
