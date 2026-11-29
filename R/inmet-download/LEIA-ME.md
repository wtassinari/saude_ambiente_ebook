# Scripts do R-INMET-download (cópia local)

Esta pasta contém os dois scripts do projeto **R-INMET-download**, de Rodrigo Lustosa, incluídos no material do curso para que o capítulo 7 seja reproduzível sem depender de download externo.

- Repositório original: <https://github.com/rodrigolustosa/R-INMET-download>
- Versão copiada: commit `f4b2bfb997832073311ceafa894fc9a350593617` (branch `main`, janeiro de 2026)
- Licença: MIT (arquivo `LICENSE` nesta pasta, © 2023 Rodrigo Lustosa)

## O que cada script faz

| Arquivo | Fonte que acessa | Como funciona | Quando usar |
|:---|:---|:---|:---|
| `inmet_download_1.R` | `portal.inmet.gov.br/dadoshistoricos` | Monta a URL do ZIP anual (todas as estações em um arquivo por ano), baixa, descompacta e empilha | Caminho preferível: séries históricas do BDMEP, sem navegador |
| `inmet_download_2.R` | `tempo.inmet.gov.br` | Usa `RSelenium` para abrir a tabela de cada estação e período e raspar o HTML | Alternativa quando o endpoint de massa muda ou quando se quer dado ainda não consolidado |

## Parâmetros a ajustar no topo de cada script

```r
dir_data_input  <- "database/aux/..."   # pasta de cache dos arquivos baixados
dir_data_output <- "database/output"     # onde o CSV consolidado é gravado
file_output     <- "01_inmet.csv"        # nome do arquivo final
date_hour_start <- ymd_hm("2018-01-01 00:00")   # início do período
date_hour_end   <- ymd_hm("2022-01-01 00:00")   # fim do período
station_ids     <- c("A602")             # vazio = todas as estações
```

Os caminhos são relativos ao diretório de trabalho: rode o script com o projeto aberto na raiz (`saude_ambiente_ebook.Rproj`), ou troque por `here::here(...)` para não depender do diretório corrente.

## Como o curso usa estes scripts

O capítulo 7 explica o que eles fazem, quais são suas fragilidades (layout de portal que muda sem aviso, limite de requisições, ausência de controle de qualidade) e por que o download deve ser encapsulado em função com `tryCatch()`, gravando um arquivo por estação-ano. O exemplo executado no capítulo não chama os scripts, porque o portal do INMET não é acessível do ambiente de build do livro: usa um arquivo didático no layout exato do BDMEP.

## Dependências

- `inmet_download_1.R`: `tidyverse`, `stringr`, `stringi`, `lubridate`, `RCurl`
- `inmet_download_2.R`: `tidyverse`, `stringr`, `stringi`, `lubridate`, `RSelenium`, `base64enc`, mais um driver de navegador (Chrome/Firefox) para o Selenium
