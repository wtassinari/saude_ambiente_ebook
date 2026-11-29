# ---------------------------------------------------------------------------
# 04-indicadores-sociais.R
# Indicadores socioeconômicos municipais com o pacote sidrar (API do SIDRA/IBGE)
#
# Entrada : dados/brutos/municipios_rj.csv, dados/brutos/populacao_rj.csv
# Saída   : dados/processados/indicadores_sociais.rds
#           dados/processados/indicadores_sociais.csv
#
# Tabelas usadas
#   6579  Estimativas de população residente (2015-2021)  -> já baixada em outro script
#   4714  Censo 2022: população residente                 -> idem
#   10295 Censo 2022: rendimento domiciliar per capita   -> baixada aqui (variáveis 13431 e 13534)
#
# A tabela 10295 vem quebrada por sexo, cor/raça e grupo de idade.
# Para o indicador municipal, usamos a linha "Total" nas três classificações.
# ---------------------------------------------------------------------------

library(sidrar)
library(readr)
library(dplyr)
library(tidyr)
library(here)

dir_brutos <- here("dados", "brutos")
dir_proc   <- here("dados", "processados")

municipios <- read_csv(file.path(dir_brutos, "municipios_rj.csv"), show_col_types = FALSE)
populacao  <- read_csv(file.path(dir_brutos, "populacao_rj.csv"),  show_col_types = FALSE)

# A API espera os códigos separados por vírgula, com 7 dígitos
codigos <- paste(sprintf("%07d", as.integer(municipios$id_municipio)), collapse = ",")

# --- Rendimento domiciliar per capita (Censo 2022) -------------------------
# 13431 = valor médio mensal (R$); 13534 = valor mediano mensal (R$)
renda_bruta <- get_sidra(
  api = sprintf("/t/10295/n6/%s/v/13431,13534/p/2022", codigos)
)

renda <- renda_bruta |>
  filter(Sexo == "Total", `Cor ou raça` == "Total", `Grupo de idade` == "Total") |>
  transmute(
    id_municipio = sprintf("%07d", as.integer(`Município (Código)`)),
    variavel     = ifelse(`Variável (Código)` == "13431", "renda_media", "renda_mediana"),
    valor        = as.numeric(Valor)
  ) |>
  pivot_wider(names_from = variavel, values_from = valor) |>
  rename(
    renda_media_percapita   = renda_media,
    renda_mediana_percapita = renda_mediana
  )

# --- População de 2022 (para denominador e para conferência) ----------------
pop_2022 <- populacao |>
  filter(ano == 2022) |>
  transmute(id_municipio = sprintf("%07d", as.integer(id_municipio)),
            populacao_2022 = populacao)

# --- Junção e gravação ------------------------------------------------------
indicadores <- municipios |>
  transmute(id_municipio = sprintf("%07d", as.integer(id_municipio)),
            municipio) |>
  left_join(pop_2022, by = "id_municipio") |>
  left_join(renda,    by = "id_municipio") |>
  arrange(municipio)

# Checagem rápida: nenhum município pode ficar sem renda
stopifnot(sum(is.na(indicadores$renda_media_percapita)) == 0)

saveRDS(indicadores, file.path(dir_proc, "indicadores_sociais.rds"))
write_csv(indicadores, file.path(dir_proc, "indicadores_sociais.csv"))

message("indicadores_sociais.rds: ", nrow(indicadores), " municípios")
print(summary(indicadores[, c("renda_media_percapita", "renda_mediana_percapita")]))
