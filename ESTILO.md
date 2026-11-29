# Guia de estilo do ebook (para quem escreve ou revisa capítulos)

Público: profissionais de saúde e ambiente, de recém-formados a doutores, **sem experiência em programação e com pouca base estatística**. O material precisa ser compreensível por quem nunca abriu o R, sem virar superficial para quem já pesquisa.

## Princípios

1. **Uma ideia por seção.** Se um trecho introduz duas ideias, ele vira duas seções.
2. **Comece pelo problema, não pela função.** Antes de mostrar `fetch_datasus()`, diga o que se quer responder e por que aquele dado ajuda.
3. **Código curto e comentado em português.** Blocos com mais de ~15 linhas devem ser quebrados ou explicados linha a linha.
4. **Nada de jargão sem tradução.** Na primeira aparição, o termo vem com explicação entre parênteses ou em uma frase. Ex.: "agregação (juntar várias linhas em uma só, por exemplo somando os casos do mês)".
5. **Sem matemática decorativa.** Fórmulas só quando mudam a decisão prática. Nada de notação que não seja usada depois.
6. **Toda afirmação metodológica tem consequência prática.** "Isso importa porque…".
7. **Tom direto, sem entusiasmo artificial.** Nada de "poderoso", "incrível", "revolucionário". Nada de emoji.

## Estrutura de cada capítulo

```markdown
## Título do capítulo

::: {.callout-tip}
## Objetivos do capítulo
Ao final deste capítulo, você deverá ser capaz de:
- (3 a 5 itens, verbos de ação, linguagem simples)
:::

::: {.callout-note}
## Slides do Capítulo N
[Clique aqui para acessar a apresentação](apresentacoes/NN-nome_slides.html){target="_blank"}
:::

(seções ## ..., com ### quando necessário)

## Resumo do capítulo
- (5 a 7 marcadores com o que fica)
```

Ao final de cada seção densa, inclua **um** destes recursos, sem repetir o mesmo tipo duas vezes seguidas:

- `::: {.box-dica}` — atalho prático ("faça assim").
- `::: {.box-dica2}` — erro comum ("isto costuma dar errado porque…").
- `::: {.box-dica3}` — aprofundamento opcional, para quem já tem base.
- `::: {.callout-warning}` — consequência de fazer errado.
- `::: {.fonte-dados}` — de onde vem o dado, período, limitações.

Caixas de nível: use `box-dica3` para o conteúdo que **saiu** do corpo do texto por ser avançado (DLNM, LISA, GAM, padronização). Assim o material nivelado por baixo não perde o conteúdo para quem quer ir além.

## Código

- Sempre `library()` explícito no primeiro bloco que usa o pacote.
- Caminhos com `here::here()`, nunca absolutos.
- `#| echo: true` quando o aluno deve ver o código; `#| eval: false` quando o código depende de acesso externo indisponível.
- Nomes de objetos em português, curtos: `dengue`, `focos`, `painel`, `malha`.
- Um `glimpse()` ou `head()` logo depois de baixar algo, para o aluno ver o que chegou.
- Tabelas com `knitr::kable()` e `#| label: tbl-...`; figuras com `#| label: fig-...` e `#| fig-cap`.
- Toda figura precisa de `fig-alt`.

## Figuras

- Paleta: primária `#1f4e5f`, destaque `#17a589`, alerta/fogo `#d35400`.
- `theme_minimal(base_size = 11)` ou `theme_void()` para mapas.
- Rótulos em português, unidades no eixo, fonte na legenda quando o dado é externo.
- Nada de título dentro da figura quando o `fig-cap` já diz o mesmo.

## Dados reais do projeto (Rio de Janeiro, 2015–2023)

| Arquivo em `dados/processados/` | Conteúdo |
|:---|:---|
| `painel_municipio_mes.rds` | 92 municípios × 108 meses: casos de dengue, focos, clima (t2m, precip), população, PIB, uso do solo |
| `focos_municipio_mes.rds` | focos agregados por município-mês |
| `dengue_municipio_mes.rds` | casos de dengue por município-mês |
| `indicadores_sociais.rds` | população 2022, renda média e mediana per capita (SIDRA 10295) |
| `malha_rj.rds`, `malha_uf_rj.rds`, `malha_brasil.rds` | malhas do `geobr` (coluna de geometria: `geom`) |
| `clima_municipio_mes.rds` | temperatura e chuva por município-mês (reanálise NASA POWER) |

Regras de junção: `id_municipio` é `character` de 7 dígitos; `ano_mes` é `Date` (primeiro dia do mês); carregar `library(sf)` antes de juntar com malha, senão a classe `sf` se perde.

## O que evitar

- Listas de funções sem contexto ("o pacote tem 40 funções").
- Comparações "pacote A é melhor que B" sem critério explícito.
- Trechos que só funcionam com internet e falham sem aviso: sempre diga o que fazer se o download falhar.
- Referência a capítulos que não existem mais (a numeração mudou: são 13 capítulos + referências).
## Slides (apresentacoes/)
- Um deck por capítulo: `apresentacoes/NN-nome_slides.qmd`, com `subtitle` = "Saúde e Ambiente no R — Módulo NN" (o número do deck é o número do capítulo).
- 12 a 16 slides por deck: título, problema, tabela ou código curto, armadilhas, exercícios e resumo; o último slide aponta o próximo módulo.
- Tabelas de até 7 linhas; código de até 10 linhas; sem figura obrigatória (o deck é roteiro, o capítulo é o texto).
- A logo do INI/FIOCRUZ entra automaticamente no canto inferior direito por `apresentacoes/slides.css`; não é preciso inserir imagem em cada slide.
- Renderize sempre depois do livro: `quarto render apresentacoes` (o render do livro apaga `docs/apresentacoes/`).
