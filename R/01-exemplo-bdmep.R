# -----------------------------------------------------------------------------
# Gera o arquivo didático no layout BDMEP/INMET usado no capítulo 7.
# Valores diários de reanálise NASA POWER, reorganizados no layout do INMET.
# -----------------------------------------------------------------------------
suppressPackageStartupMessages({
  library(readr); library(dplyr); library(stringr); library(httr); library(lubridate)
})

dir_brutos <- here::here("dados", "brutos")
estacoes <- read_csv(file.path(dir_brutos, "estacoes_inmet.csv"), show_col_types = FALSE)

est_rj <- estacoes |>
  filter(grepl("RIO DE JANEIRO", estacao, ignore.case = TRUE) | id_municipio == "3304557") |>
  arrange(estacao)

estacao_alvo <- est_rj |> filter(id_estacao == "A602") |> slice(1)
if (nrow(estacao_alvo) == 0) estacao_alvo <- slice(est_rj, 1)
print(estacao_alvo)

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
print(head(diario)); print(nrow(diario))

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

cat("OK - arquivo gerado\n")
