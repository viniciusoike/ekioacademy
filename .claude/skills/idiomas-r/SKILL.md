---
name: idiomas-r
description: Idiomas atuais de ggplot2 (>= 4.0.1) e dplyr (>= 1.2) exigidos nas aulas da Academy. Use sempre que escrever ou revisar código R em uma aula, receita ou chunk com eval false, inclusive mudanças pequenas.
---

# Idiomas atuais de ggplot2 e dplyr

As aulas usam ggplot2 >= 4.0.1 e dplyr >= 1.2. Escreva o código já no idioma
atual. Não espere o checador apontar o erro.

`tests/idiomas.R` e `tests/aulas.R` são a fonte da verdade: cada regra ali vira
falha em `Rscript tests/checar-aulas.R`. Esta skill resume as regras e acrescenta
preferências que o checador não detecta. Quando as duas divergirem, vale o
checador; corrija a skill.

## ggplot2

- Use `theme_sub_axis_x()`, `theme_sub_legend()`, `theme_sub_panel()`,
  `theme_sub_plot()` e `theme_sub_strip()` para ajustar cada parte do
  gráfico. `theme()` fica para `text`, `geom`, paletas e o que não tem subtema.
- Títulos ficam em `labs()`, nunca em `xlab()`, `ylab()` ou `ggtitle()`.
- Use `linewidth` em linhas e bordas, e `transform` nas escalas.
- Guias recebem `theme = theme_sub_legend(...)`.
- Use `set_theme()`, `get_theme()` e `update_theme()`.
- Troque x e y em vez de usar `coord_flip()`, e use `coord_radial()` no lugar
  de `coord_polar()`.
- Use `after_stat()`, `size.unit = "pt"` e `margin_auto()`.

## dplyr

- Agrupe com `.by` em `summarise()`, `mutate()`, `filter()`, `reframe()` e
  `slice_*()`. Não escreva `group_by() |> summarise()`.
- Use `reframe()` quando o resumo devolve mais de uma linha por grupo.
- Junte com `join_by()`: `left_join(a, b, join_by(id))` e
  `join_by(cod == codigo)`.
- Use `across()` para aplicar funções a colunas e `pick()` para só
  selecioná-las. Os verbos `_at`, `_if` e `_all` saíram.
- Use `rename_with()` para renomear com uma função.
- Use `case_when()` com `.default`, não `TRUE ~`. Quando os casos cobrem tudo,
  prefira `.unmatched = "error"`.
- Recodifique com `recode_values()` (todos os valores) e `replace_values()`
  (alguns valores). Para trocar valores por condição, use `replace_when()`.
  `case_match()` e `recode()` saíram.
- Para descartar linhas, prefira `filter_out()` a `filter(!...)`. Ele não
  descarta `NA` por engano. Para juntar condições com `|`, use
  `when_any()`; com `&`, `when_all()`.
- Use `slice_max()`, `slice_min()` e `slice_sample()`, nunca `top_n()` ou
  `sample_n()`.
- Use `mutate(.keep = "none")` no lugar de `transmute()`.

## tidyr, purrr e forcats

- Separe colunas com `separate_wider_delim()`, `separate_wider_position()` ou
  `separate_longer_delim()`.
- Empilhe com `list_rbind(map(...))`, nunca `map_dfr()`.
- Use `fct_na_value_to_level()` no lugar de `fct_explicit_na()`.

## Ao ensinar

- Use uma função nova quando ela deixar a aula mais clara.
- `filter(x != "a")` descarta as linhas em que `x` é `NA`, e
  `filter_out(x == "a")` as mantém. Ao converter um no outro, compare o número
  de linhas antes e depois.
- Uma aula pode mostrar um idioma antigo que o leitor vai encontrar por aí,
  como `group_by()`. Declare no front matter com o começo do texto da regra:
  `excecoes: ["group_by()"]`.
- Pacotes de nicho ou abandonados ficam de fora. A lista e os substitutos estão
  em `.blocked_packages`, em `tests/aulas.R`.

## Antes de entregar

```bash
Rscript tests/checar-aulas.R
Rscript -e 'testthat::test_dir("tests")'
```

`tests/idiomas.R` é uma cópia do `livro-ggplot2`. Quando uma versão nova
renomear ou substituir uma função, acrescente a regra e o teste lá, copie os
arquivos e atualize esta skill nos dois repositórios.
