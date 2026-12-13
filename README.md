# EKIO Academy

Site de ensino da [EKIO](https://ekio.io): tutoriais de R, gráficos comentados, blog e, em breve, cursos e livros. Feito em Quarto e publicado no Netlify.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `index.qmd` | Página inicial |
| `tutorials/` | Tutoriais, uma pasta por tema; a listagem fica em `index.qmd` |
| `weekly-charts/charts/` | Um `.qmd` por gráfico; imagens em `assets/images/weekly-charts/` |
| `blog/posts/` | Posts do blog, uma pasta por post |
| `tests/` | Verificações das aulas e seus testes |
| `cursos.qmd`, `livros.qmd` | Ofertas em preparação |
| `static/theme.scss` | Tema, a partir dos tokens de `ekio/design/marca` |
| `static/tiles.ejs` | Template das grades de imagem |
| `static/images/art/` | Arte editorial, a mesma série do ekio-site |

## Publicar

```sh
quarto render
```

Tutoriais e posts executam R. O resultado fica em `_freeze/`, que vai para o git, e o projeto usa `freeze: true`, então o Netlify renderiza o site sem R. As seções abaixo mostram como atualizar uma aula ou um tutorial antigo.

Todo tutorial e gráfico precisa de `image:` no front matter; a imagem é o card na listagem.

## Aulas

Os tutoriais estão sendo reescritos como aulas, com versões atuais dos pacotes. As aulas usam o `renv.lock`, e o `.Rprofile` interrompe o render em versões antigas e em chamadas obsoletas.

```sh
export LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
Rscript -e 'renv::restore()'
quarto render tutorials/dados/nome-da-aula/index.qmd
Rscript tests/checar-aulas.R
Rscript -e 'testthat::test_dir("tests")'
```

O `checar-aulas.R` verifica o código, o front matter, os links e os pacotes. Uma aula que ensina um idioma antigo o declara no front matter, como em `excecoes: ["group_by()"]`.

Os tutoriais antigos e os posts do blog ficam fora do `renv.lock`. Para renderizar um deles com os pacotes da máquina, ignore o `.Rprofile` do projeto:

```sh
R_PROFILE_USER=/dev/null quarto render caminho/do/arquivo.qmd --execute
```
