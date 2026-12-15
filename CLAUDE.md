# EKIO Academy

Site de ensino da EKIO, em português. Quarto + Netlify.

## Seções

Tutoriais (`tutorials/`), Gráficos (`weekly-charts/charts/`), Blog (`blog/posts/`), Cursos (em preparação) e Livros. Thumbnails ausentes estão na issue #12. Sem inglês, sem preços, sem ofertas que não existem.

## Identidade visual

* Segue a marca EKIO (`../design/marca/MARCA.md`) em versão mais leve: página cinza `#F1F1F1`, branco `#FEFEFE` como segunda superfície, navy nos títulos e links. Só fonte sem serifa: Host Grotesk no site, Fira Code no código.
* Imagem em primeiro lugar: grades de tiles (imagem + título curto), com hierarquias variadas (grande, média, pequena).
* Evitar: título à esquerda e imagem à direita; pilha de rótulo + título + subtítulo; ícones; títulos em caixa alta; caixas com sombra ou borda arredondada.
* Arte editorial: técnica da série Hokusai do ekio-site em tom claro; prompts em `_design/image-prompts.md`. A arte nunca carrega texto. Gráficos são saída real do ggplot2/ekioplot.

## Código

* R: tidyverse style guide, `|>`, `{cli}` para mensagens.
* `_freeze/` vai para o git; o Netlify não roda R.

## Aulas

* Tutoriais reescritos ficam em `tutorials/dados/` e `tutorials/graficos/`. Antes de escrever código para eles, leia a skill `idiomas-r`. Depois, rode `Rscript tests/checar-aulas.R` e `Rscript -e 'testthat::test_dir("tests")'`.
* `tests/idiomas.R`, `tests/checar-idiomas.R` e `tests/test-idiomas.R` são cópias do `livro-ggplot2`. Mude lá primeiro e copie. Regras só da Academy ficam em `tests/aulas.R`.
* A aula ensina a chegar a um gráfico correto e legível. O acabamento é assunto do livro de ggplot2.
* As aulas usam ggplot2 puro, sem `ekioplot`, e nada no `.Rprofile` pode mudar o resultado que o leitor obtém.
* O plano fica em `_drafts/tutorials-plan.md`, só no checkout principal (`~/GitHub/ekio/ekio-academy`). Toda rodada atualiza as seções "Where are we" e "What's next" no topo dele.
