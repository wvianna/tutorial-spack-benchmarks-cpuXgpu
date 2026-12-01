# AGENTS.md — Regras Permanentes do Projeto

> **Nenhum agente pode alterar código ou submissões sem antes ler este arquivo.**
> Estudo HPC-IA: ambiente Spack reprodutível com validação GEMM FP32 em cluster Slurm.
> Documentação em pt-BR; identificadores de código em inglês; comentários de código em pt-BR.

Este arquivo reflete o estado **verificado** do cluster em 2026-12-01. Versões
anteriores descreviam um projeto de firmware ESP8266 e não se aplicam a este repositório.

## 1. Ordem de leitura obrigatória

1. `AGENTS.md` (este arquivo)
2. `README.md` (visão do projeto e comandos)
3. `HANDOFF.md` (estado atual, pendências e continuidade)
4. `TUTORIAL-SPACK.md` (regras operacionais de Spack)
5. `docs/escopo.md` → `docs/roteiro.md` (pergunta experimental e procedimento)
6. `hpc-ia/spack.yaml` e `hpc-ia/spack.lock` (o que é realmente executado)
7. Código ou script do componente afetado

Em caso de conflito: o `spack.lock` prevalece sobre suposições de versão; o escopo
aprovado prevalece sobre hábitos; `docs/descricao.txt` (se existir) não é editado.

## 2. Visão geral

Repositório de engenharia de software científico, não de aplicação. Entregas:

- ambiente Spack de projeto em `hpc-ia/` (`cmake`, `ninja`, `openblas` da árvore do
  usuário; `cuda` 12.4.1 como externo institucional);
- scripts de ativação, build e submissão (`scripts/`);
- jobs Slurm que executam um único binário GEMM em CPU, 1 GPU e 2 GPUs (`jobs/`);
- resultados auditáveis em `reports/` (não versionado);
- artigo científico em `docs/artigo/`.

O cluster é operado por terceiros. Este projeto **não** instala nem reconfigura
Slurm, drivers, NFS, CUDA ou o cluster.

## 3. Estrutura de diretórios

```text
hpc-ia/                    # ambiente Spack do projeto (diretório, não aparece em spack env list)
  spack.yaml               # specs, externo CUDA, concretizer   -> VERSIONADO
  spack.lock               # concretização (reprodutibilidade)  -> VERSIONADO
  .spack-env/view/         # view gerada na ativação           -> NÃO versionada
scripts/                   # env-common.sh, build.sh, slurm-common.sh, submit-all.sh, inspect-cluster.sh
jobs/                      # cpu-node, gpu-cpu, gpu-one, gpu-two (.sbatch)
src/gemm_bench.cpp         # benchmark CPU (cblas) / GPU / multi-GPU (cuBLAS)
CMakeLists.txt             # C++17 + CUDA, arch sm_86
reports/                   # resultados e metadados             -> NÃO versionado
build/                     # artefatos de compilação            -> NÃO versionado
docs/                      # escopo, roteiro, notas de Spack e artigo
docs/artigo/               # artigo científico em LaTeX
```

## 4. Comandos importantes

| Ação | Comando |
|---|---|
| Inventário do cluster (somente leitura) | `bash scripts/inspect-cluster.sh > reports/cluster-inventory.txt` |
| Ativar ambiente | `spack env activate ./hpc-ia` |
| Concretizar | `spack -e hpc-ia concretize -f` |
| Listar specs do ambiente | `spack -e hpc-ia find` |
| Compilar | `./scripts/build.sh` |
| Job CPU (partição cpu) | `sbatch jobs/cpu-node.sbatch` |
| Job CPU no nó GPU | `sbatch jobs/gpu-cpu.sbatch` |
| Job 1 GPU | `sbatch jobs/gpu-one.sbatch` |
| Job 2 GPUs | `sbatch jobs/gpu-two.sbatch` |
| Matriz de testes | `N_LIST="2048 4096" REPS=7 ./scripts/submit-all.sh` |
| Compilar artigo | `cd docs/artigo && latexmk -pdf main.tex` |

Submissão sempre a partir da raiz do projeto (`SLURM_SUBMIT_DIR`).

## 5. Regras de ambiente Spack (não violar)

- **Nunca escrever** em `/opt/software/spack` (instalação institucional, árvore de
  terceiros). O `install_tree` do usuário vem de `~/.spack/config.yaml`.
- **Nunca rodar `spack spec`, `spack concretize` ou `spack install` em nó de cálculo.**
  Esses comandos tentam bootstrap/rede e **travam** indefinidamente nos nós. Concretizar
  apenas no nó de login; nos jobs, usar o `spack.lock` já existente.
- Em shell não interativo (jobs), carregar antes: `source "$(spack location -r)/share/spack/setup-env.sh"`.
- O CUDA é **externo** (`buildable: false`): não entra na view e não é retornado por
  `spack find <nome>`. Resolver o prefixo lendo `hpc-ia/spack.lock`
  (`concrete_specs[*].external.path`), como faz `scripts/env-common.sh`.
- Ao mudar versão de um externo, alterar **junto** `spec:` e `prefix:` no `spack.yaml`
  e reconcretizar. Divergência produz `Cannot satisfy 'pkg@versao'`.
- Fixar versões no `spack.yaml`. Não usar specs sem versão para pacotes do ambiente.
- `openblas` deve manter `threads=openmp`, caso contrário `OMP_NUM_THREADS` não governa
  o paralelismo e os resultados não são comparáveis.
- Versionar `spack.yaml` **e** `spack.lock`. Não commitar `.spack-env/`, `build/` ou `reports/`.
- Não instalar pacote novo nem trocar `install_tree` sem justificativa registrada.
- O toolkit em `/usr/local/cuda-12.9` **não é usado**: excede o driver 550.54.14 do nó GPU.

## 6. Regras de execução, medição e evidência

- Submissão apenas via `sbatch`, a partir da raiz do projeto. `srun` interativo somente
  em nó já alocado.
- **Um único binário** serve a todas as configurações. Não recompilar por job nem
  compilar com flags diferentes entre execuções comparadas.
- Nunca executar benchmark no nó de login/gerenciamento.
- Toda execução deve produzir `reports/metadata-*.txt` com: nó, job ID, partição,
  `CUDA_VISIBLE_DEVICES`, threads, variante do OpenBLAS, versão do `nvcc`, driver e
  UUIDs das GPUs. Sem metadados, o resultado não é evidência.
- Registrar sempre `N`, `REPS`, número de threads e a janela de execução.
- Reportar **kernel** e **end-to-end** separadamente; nunca apresentá-los como
  intercambiáveis.
- Relatar o erro absoluto máximo da GPU contra a referência CPU.
- Níveis de evidência aceitos: `LOCAL` (nó de login, apenas sanity check),
  `SLURM-CPU`, `SLURM-GPU` (1 dispositivo), `SLURM-MULTI-GPU` (2 dispositivos).
- **Nunca** declarar resultado como controlado se o nó estava compartilhado. Registrar
  a carga concorrente como limitação.
- Não é permitido trocar `jobs/*.sbatch` para contornar erro de ambiente (ex.: remover
  `set -euo pipefail` ou ativar ambiente por caminho absoluto improvisado).

## 7. Convenções de código

- C++17; apenas BLAS e CUDA como dependências externas. Sem frameworks adicionais.
- `CMakeLists.txt` não deve embutir caminho absoluto de CUDA. O `nvcc` vem de
  `-DCMAKE_CUDA_COMPILER=...`, definido por `scripts/build.sh`.
- `cblas.h` é localizado por `find_path`; não depender de `BLAS::BLAS` para includes.
- Identificadores e saída CSV em inglês; mensagens de erro e comentários em pt-BR.
- Scripts bash: `set -euo pipefail`, caminhos derivados de `BASH_SOURCE`, nenhuma
  dependência de diretório corrente implícita.
- Nenhuma `String` acumulada, buffer estático de tamanho fixo, sem alocação no laço
  de medição.
- Não alterar a semântica de medição (descarte da primeira repetição, mediana) sem
  atualizar metodologia e resultados.

## 8. Metodologia (não alterar sem registrar)

- GEMM FP32 quadrado; CPU por `cblas_sgemm`, GPU por `cublasSgemm`.
- Primeira repetição descartada como aquecimento; reportar a mediana.
- GFLOP/s = `2*N^3 / t / 1e9`; speedup = `t_CPU / t_GPU`.
- Referência principal é a CPU **do próprio nó GPU**; nós de CPU são referências
  adicionais, não comparação controlada por arquitetura.
- Multi-GPU é divisão de linhas em um nó; **não** é MPI e não mede escalonamento entre nós.
- O modo multi-GPU não reporta end-to-end; não inferir esse tempo.
- Comparar apenas execuções com mesmo `N`, mesma precisão, mesmo binário e mesma
  política de threads.

## 9. Documentação, mudança e licença

- Atualizar `HANDOFF.md` ao final de cada fase e sempre que restar pendência de medição.
- Atualizar `README.md` quando comandos, caminhos ou resultados mudarem.
- Atualizar `docs/artigo/` quando novos dados forem coletados; **nunca** preencher
  marcadores `[A CONFIRMAR]` com suposições.
- Registrar desvios como `SPEC_DEVIATION` em `HANDOFF.md`, com causa e impacto.
- Não fazer commit automaticamente; commits atômicos apenas quando solicitados.
- Licença Apache 2.0 — Copyright 2026 William.
