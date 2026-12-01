# Artigo — Ambiente Spack reprodutível e GEMM FP32 em Slurm

Projeto LaTeX do artigo científico consolidado a partir das medições realizadas em
2026-12-01 no cluster (bartolomeu-dias, vasco-da-gama, pedro-alvares-cabral).

## Compilar

```bash
cd docs/artigo
latexmk -pdf -interaction=nonstopmode main.tex
```

Ou manualmente (BibTeX clássico, sem biber):

```bash
pdflatex -interaction=nonstopmode main.tex
bibtex main
pdflatex -interaction=nonstopmode main.tex
pdflatex -interaction=nonstopmode main.tex
```

Saída: `main.pdf`.

## Estrutura

```text
docs/artigo/
├── main.tex            # preâmbulo, título, resumo, includes
├── references.bib      # referências verificáveis
├── sections/
│   ├── introduction.tex
│   ├── literature.tex
│   ├── methodology.tex
│   ├── results.tex
│   ├── discussion.tex
│   └── conclusion.tex
├── README.md
└── .gitignore
```

## Origem dos dados

Todos os números vêm de arquivos de resultado reais:

| Seção | Fonte |
|---|---|
| Tabela de recursos | `sinfo`, `scontrol show node` |
| Tabela de specs | `spack -e hpc-ia find`, `hpc-ia/spack.lock` |
| Tabela de resultados (N=2048) | `reports/gemm-*-26547..26550.out` |
| Rodada de verificação (N=1024) | `reports/gemm-*-26543..26546.out` |
| Driver, UUIDs, versões | `reports/metadata-*-26550.txt` |
| Inventário do cluster | `reports/cluster-inventory.txt` |

## Pendências editoriais

Marcadores explícitos que precisam ser preenchidos antes de qualquer submissão:

- Nome completo do autor, instituição e e-mail.
- Agradecimentos e fonte de financiamento.
- Definição do veículo (periódico ou evento) e adequação do template.
- Referências marcadas como `[A VALIDAR]` no `.bib`, se houver.
