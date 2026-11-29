# Saúde e Ambiente no R

**Integração e análise exploratória de dados de saúde em nível ecológico e de dados ambientais**

Curso em formato de ebook (Quarto) sobre como acessar, organizar, integrar e analisar dados de saúde pública e de meio ambiente no R. O material foi desenhado para um público heterogêneo — de recém-formados a doutores — **sem experiência prévia em programação ou análise estatística**: o capítulo 2 começa do zero, na instalação do R.

[![Publicado com Quarto](https://img.shields.io/badge/Quarto-1.7-75AADB?logo=quarto)](https://quarto.org)
[![R](https://img.shields.io/badge/R-4.3%2B-276DC3?logo=r)](https://www.r-project.org)
[![Licença: CC BY-SA 4.0](https://img.shields.io/badge/Licen%C3%A7a-CC%20BY--SA%204.0-lightgrey)](https://creativecommons.org/licenses/by-sa/4.0/deed.pt-br)

## O que o curso cobre

Treze capítulos em cinco partes, cada um com um deck de slides próprio:

| Parte | Capítulos | Conteúdo |
|:---|:---|:---|
| I — Começando | 1–3 | Por que integrar dados, o R do zero, fontes e pacotes |
| II — Baixando | 4–7 | `microdatasus`, `queimadasR`, `datazoom.amazonia`, `sidrar` e `censobr` |
| III — Integrando | 8–9 | Agregação por município-mês, painel, denominador, validação e dicionário |
| IV — Explorando | 10–12 | Séries temporais (STL, Mann-Kendall, CCF), mapas temáticos (Moran, LISA), estudo de caso |
| V — Fechando | 13–14 | Trabalho final e referências |

Todo o percurso é guiado por três grupos de variáveis: **saúde** (desfecho), **ambientais** (clima, fogo e uso do solo) e **socioeconômicas** (contexto e confundidores).

### Escopo de pacotes

| Grupo | Pacote | Papel |
|:---|:---|:---|
| Saúde | `microdatasus` | SIM, SINAN, SINASC, SIH — microdado do DATASUS |
| Fogo | `queimadasR` | Focos do BDQueimadas/INPE com FRP e município |
| Uso do solo | `datazoom.amazonia` | PRODES, DETER, MapBiomas, SEEG, PAM/PPM, PIB |
| Social | `sidrar` (principal) e `censobr` (complemento) | População, renda, PIB, Censo |
| Clima | — | Entra como **coluna pronta** de reanálise NASA POWER no painel |

`PNADcIBGE` e `PNSIBGE` aparecem apenas em uma caixa do capítulo 7: exigem desenho amostral e não descem ao município. A comparação entre os quatro pacotes sociais (tempo de download, volume e nível geográfico) está no capítulo 7.

## Estrutura do projeto

```
saude_ambiente_ebook/
├── _quarto.yml                  # configuração do livro e do menu de slides
├── index.qmd                    # página inicial
├── 01-por-que.qmd ... 14-referencias.qmd
├── apresentacoes/               # 13 decks revealjs (um por capítulo)
│   ├── _quarto.yml
│   ├── slides.css               # logo INI/FIOCRUZ no canto inferior direito
│   └── logo-ini-fiocruz.png
├── dados/
│   ├── brutos/                  # dados originais
│   └── processados/             # produtos intermediários (.rds)
├── R/
│   ├── 00-preparar-dados.R      # coleta: focos, clima NASA POWER, dengue, população, uso do solo
│   ├── 01-exemplo-bdmep.R       # arquivo didático no layout BDMEP (opcional)
│   ├── 02-uso-do-solo.R         # PAM/PPM -> indicadores municipais
│   ├── 03-populacao-painel.R    # população e atualização do painel
│   └── 04-indicadores-sociais.R # SIDRA 10295 -> renda média e mediana
├── figuras/                     # capa, ícone, ilustrações, logo
├── styles.css                   # identidade visual
├── references.bib               # bibliografia (ABNT)
└── docs/                        # site renderizado (GitHub Pages)
```

## Como reproduzir

1. Instale o [R](https://cran.r-project.org) (≥ 4.3) e o [Quarto](https://quarto.org/docs/get-started/) (≥ 1.4).
2. Instale os pacotes:

```r
install.packages(c(
  "tidyverse", "lubridate", "janitor", "here", "knitr",
  "sf", "terra", "geobr", "tmap", "spdep", "classInt", "patchwork",
  "tsibble", "feasts", "fabletools", "Kendall", "trend", "slider", "viridis"
))
# pacotes do curso
install.packages(c("microdatasus", "sidrar", "censobr"))
remotes::install_github("datazoompuc/datazoom.amazonia")
remotes::install_github("wtassinari/queimadasR")
```

3. Gere os dados (scripts na ordem):

```bash
Rscript R/00-preparar-dados.R
Rscript R/02-uso-do-solo.R
Rscript R/03-populacao-painel.R
Rscript R/04-indicadores-sociais.R
```

4. Renderize o livro e os slides:

```bash
quarto render               # livro -> docs/
quarto render apresentacoes # slides -> docs/apresentacoes/
```

A ordem importa: `quarto render` do livro recria `docs/` do zero e apaga `docs/apresentacoes/`. Renderize sempre o livro **antes** dos slides.

Os 13 decks compartilham a mesma pasta de bibliotecas (`apresentacoes/_quarto.yml` → `lib-dir: site_libs`), o que mantém o site em ~30 MB. Todos herdam o `slides.css`, que posiciona a logo do INI/FIOCRUZ no canto inferior direito de cada slide.

## Capítulos e apresentações

| Cap. | Título | Arquivo | Slides |
|:---|:---|:---|:---|
| 1 | Por que integrar dados | `01-por-que.qmd` | `01-por-que_slides.qmd` |
| 2 | O R do zero | `02-r-do-zero.qmd` | `02-r-do-zero_slides.qmd` |
| 3 | Fontes e pacotes | `03-fontes.qmd` | `03-fontes_slides.qmd` |
| 4 | `microdatasus` | `04-microdatasus.qmd` | `04-microdatasus_slides.qmd` |
| 5 | `queimadasR` | `05-queimadas.qmd` | `05-queimadas_slides.qmd` |
| 6 | `datazoom.amazonia` | `06-amazonia.qmd` | `06-amazonia_slides.qmd` |
| 7 | `sidrar` e `censobr` | `07-sociais.qmd` | `07-sociais_slides.qmd` |
| 8 | Agregar | `08-agregar.qmd` | `08-agregar_slides.qmd` |
| 9 | O painel | `09-painel.qmd` | `09-painel_slides.qmd` |
| 10 | Séries temporais | `10-series.qmd` | `10-series_slides.qmd` |
| 11 | Mapas temáticos | `11-mapas.qmd` | `11-mapas_slides.qmd` |
| 12 | Estudo de caso | `12-caso.qmd` | `12-caso_slides.qmd` |
| 13 | Trabalho final | `13-trabalho.qmd` | `13-trabalho_slides.qmd` |
| 14 | Referências | `14-referencias.qmd` | — |

## Publicação

O site é publicado a partir da pasta `docs/` na branch `main`. Há dois caminhos:

- **GitHub Actions** (recomendado): o workflow `.github/workflows/publish.yml` renderiza e publica a cada push;
- **Manual**: `quarto render` e commit da pasta `docs/`, com Pages configurado para servir a partir de `main/docs`.

## Fontes de dados

Os exemplos usam dados públicos de: DATASUS (SIM, SIH, SINAN, SINASC), INPE (BDQueimadas, PRODES, DETER), MapBiomas e SEEG (via `datazoom.amazonia`), IBGE (SIDRA, Censo, PAM, PPM, malhas), InfoDengue (Fiocruz/FGV) e NASA POWER (reanálise de temperatura e chuva). Cada capítulo informa a fonte, o período e as limitações conhecidas.

## Como citar

```
TASSINARI, Wagner. Saúde e Ambiente no R: integração e análise exploratória de
dados de saúde e ambientais. 2026. Ebook (Quarto). Disponível em:
https://github.com/wtassinari/saude_ambiente_ebook
```

## Licença

Texto e figuras sob [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pt-br). O código dos exemplos pode ser reutilizado livremente, com atribuição.
