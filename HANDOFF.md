# HANDOFF.md — Estado do projeto e continuidade

> Última atualização: **2026-12-01**
> Estado: ambiente Spack concretizado e validado; binário e jobs funcionais; artigo
> compilado com pendências editoriais.
> Nenhum commit foi realizado (o workspace não é um repositório git).

---

## 1. Onde o projeto está

| Item | Estado |
|---|---|
| Ambiente Spack `hpc-ia/` | **Concretizado** (`spack.lock` gerado), nenhuma compilação nova necessária |
| `spack.yaml` / `spack.lock` | Consistentes com o cluster verificado |
| `hpc-ia/` | Contém apenas `spack.yaml`, `spack.lock` e `.spack-env/` (view) |
| Build (`./scripts/build.sh`) | **Funcional**: CMake 3.27.9 + Ninja + `nvcc` 12.4.131 |
| Jobs Slurm | **Funcionais nas 4 configurações** (CPU, CPU no nó GPU, 1 GPU, 2 GPUs) |
| Medição `N = 2048`, 7 repetições | **Concluída** |
| Medição `N = 4096/6144/8192` | **Pendente** |
| Medição em `vasco-da-gama` | **Pendente** (nó alocado por terceiros) |
| Artigo (`docs/artigo/main.pdf`) | **Compilado**, 10 páginas, com marcadores a preencher |
| `README.md`, `TUTORIAL-SPACK.md`, `AGENTS.md` | **Atualizados** para o projeto real |

---

## 2. Fatos verificados do cluster

| Item | Valor |
|---|---|
| Spack | 0.23.1 em `/opt/software/spack` |
| `install_tree` do usuário | `/home/william.vianna/spack` (`~/.spack/config.yaml`) |
| Compilador | `gcc@8.5.0` (único registrado) |
| CMake do sistema | 3.20.2 (**insuficiente**; usar o 3.27.9 do Spack) |
| Nodes | `bartolomeu-dias`, `vasco-da-gama` (partição `cpu`); `pedro-alvares-cabral` (partição `gpu`, `gres/gpu:2`) |
| GPU | 2 × NVIDIA A2, compute capability 8.6, 15.356 MiB, driver 550.54.14 (CUDA 12.4) |
| CUDA adotado | 12.4.1 institucional, externo, `nvcc` 12.4.131 |
| CUDA descartado | `/usr/local/cuda-12.9` (excede o driver) |
| OpenBLAS | `0.3.26 threads=openmp` (árvore do usuário) |

Inventário completo: `reports/cluster-inventory.txt`.

---

## 3. Evidências coletadas

Arquivos em `reports/` (não versionado):

| Job | Conteúdo |
|---|---|
| `26547` | CPU em `bartolomeu-dias`, `N=2048`, 7 reps |
| `26548` | CPU em `pedro-alvares-cabral`, `N=2048`, 7 reps |
| `26549` | 1 × A2, `N=2048`, 7 reps |
| `26550` | 2 × A2, `N=2048`, 7 reps |
| `26543..26546` | rodada de verificação, `N=1024`, 2 reps |
| `metadata-*.txt` | nó, job ID, partição, threads, OpenBLAS, `nvcc`, driver, UUIDs |

Resultados consolidados (`N = 2048`, mediana):

| Configuração | Tempo | GFLOP/s | Speedup |
|---|---|---|---|
| CPU `bartolomeu-dias` | 41,49 ms | 414,09 | 1,02× |
| CPU `pedro-alvares-cabral` | 42,36 ms | 405,61 | 1,00× |
| 1 × A2 (kernel) | 6,00 ms | 2.865,16 | 7,06× |
| 2 × A2 (kernel) | 3,01 ms | 5.700,78 | 14,06× |

- 1 × A2: H2D 2,60 ms · D2H 1,38 ms · end-to-end 9,98 ms → speedup end-to-end 4,24×.
- Erro absoluto máximo GPU × CPU: `9,16e-05`.
- Escalonamento 1→2 GPUs: `1,99×` (≈99,5 %).

---

## 4. Como retomar

```bash
cd /home/william.vianna/spack/env

# ambiente (não rodar em nó de cálculo)
spack env activate ./hpc-ia
spack -e hpc-ia find

# build
./scripts/build.sh

# status da fila
squeue -u "$USER"

# nova rodada
N_LIST="4096" REPS=7 ./scripts/submit-all.sh
```

Leitura recomendada antes de qualquer alteração: `AGENTS.md` → `TUTORIAL-SPACK.md`
→ `docs/escopo.md`.

---

## 5. Pendências priorizadas

1. **Executar `N = 4096`** (e depois 6144/8192) verificando memória antes de submeter.
2. **Medir `vasco-da-gama`** em janela exclusiva; comparar com `bartolomeu-dias`.
3. **Repetir `N = 2048` em janela controlada**, sem carga concorrente, para substituir
   os números indicativos atuais.
4. **Adicionar tempo end-to-end ao modo multi-GPU** em `src/gemm_bench.cpp` e
   reportar eficiência sobre o tempo total.
5. **Análise de teto teórico (roofline)** da A2, após verificar especificações oficiais.
6. **Preencher marcadores do artigo**: nome completo do autor, instituição, e-mail,
   agradecimentos, financiamento e veículo de publicação.
7. Eventual ampliação para carga limitada por memória (STREAM) usando o mesmo ambiente.

---

## 6. Riscos e restrições ativas

- **`spack spec` trava em nó de cálculo** (bootstrap/rede). Nunca usar em job.
  O prefixo do CUDA é lido do `spack.lock` por `scripts/env-common.sh`.
- O CUDA externo **não entra na view**; não esperar `nvcc` no `PATH` após ativar o
  ambiente sem os scripts do projeto.
- O nó GPU é **compartilhado**; resultados atuais não são de janela controlada.
- Dependência de caminho absoluto do CUDA institucional: se a administração
  reorganizar `/opt/software`, atualizar `spec`/`prefix` e reconcretizar.
- TeX Live local **não possui** `pgfplots`, `siunitx`, `lmodern` nem fontes EC.
  O artigo usa OT1 + TikZ puro. Não reintroduzir esses pacotes sem verificar.
- `docs/*.md` anteriores citavam `./spack` e CUDA 12.4.0; corrigidos. Se encontrar
  outra referência antiga, alinhar ao estado verificado.

---

## 7. Desvios registrados

| ID | Descrição | Resolução |
|---|---|---|
| `SPEC_DEVIATION-001` | Documentação original usava ambiente `./spack` e CUDA externo 12.4.0 em `/usr/local/cuda-12.4` (inexistente) | Corrigido para `hpc-ia/` e CUDA 12.4.1 institucional |
| `SPEC_DEVIATION-002` | Manifesto Spack 0.23 não aceita `spack: environment:` | Variáveis exportadas por `scripts/env-common.sh` |
| `SPEC_DEVIATION-003` | `CMakeLists.txt` não localizava `cblas.h` | `find_path(CBLAS_INCLUDE_DIR ...)` adicionado |
| `SPEC_DEVIATION-004` | `docs/roteiro.md` previa `spack env create -d ./spack ./spack.yaml` | Substituído pelo fluxo real em `hpc-ia/` |
| `SPEC_DEVIATION-005` | Artigo não usa `pgfplots`/`siunitx` (ausentes no TeX Live local) | Gráfico em TikZ puro; unidades em texto |
| `SPEC_DEVIATION-006` | `hpc-ia/packages.yaml` reapareceu com CUDA 12.9 em `/usr/local/cuda-12.9`, contradizendo o `spack.yaml` | Arquivo removido; configuração consolidada em `hpc-ia/spack.yaml` como fonte única de verdade |

---

## 8. Arquivos-chave

```text
AGENTS.md            regras permanentes
README.md            visão do projeto com foco em Spack
TUTORIAL-SPACK.md    guia operacional de Spack (com diagramas)
HANDOFF.md           este arquivo
hpc-ia/spack.yaml    specs e externo CUDA
hpc-ia/spack.lock    concretização
scripts/env-common.sh ativação + resolução offline do CUDA
scripts/build.sh     build cmake+ninja
scripts/slurm-common.sh preparação dos jobs
jobs/*.sbatch        4 configurações de execução
docs/artigo/main.tex artigo científico (compile com latexmk)
```
