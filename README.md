# HPC-IA — Ambiente Spack reprodutível com validação em Slurm

[![QR code do repositório no GitHub](images/qrcode.png)](https://github.com/wvianna/tutorial-spack-benchmarks-cpuXgpu)

Este repositório entrega um **ambiente Spack de projeto** para o cluster Escola de Sagres
(bartolomeu-dias, vasco-da-gama e pedro-alvares-cabral) e usa um benchmark GEMM
FP32 como **caso de validação** desse ambiente em jobs Slurm.

O foco é a camada de software: concretização, pacotes externos, view, lock e
reprodução do build. O estudo CPU × GPU existe para provar que o ambiente
funciona de ponta a ponta — com um binário único, compilado uma vez, executado
nos três tipos de recurso.

> O Spack já está instalado e o Slurm já está operacional. Este projeto **não**
> instala nem reconfigura cluster, drivers, NFS ou escalonador.

## Comece aqui

```bash
spack env activate ./hpc-ia      # ambiente do projeto
spack -e hpc-ia find             # 4 specs, 1 externo (cuda)
./scripts/build.sh               # compila com cmake + ninja
```

Guia completo de Spack, com diagramas e armadilhas: [`TUTORIAL-SPACK.md`](TUTORIAL-SPACK.md).

## Estado verificado do ambiente

| Item | Valor confirmado |
|---|---|
| Spack | 0.23.1 em `/opt/software/spack` |
| `install_tree` do usuário | `/home/william.vianna/spack` (`~/.spack/config.yaml`) |
| Compilador | `gcc@8.5.0` (único registrado) |
| `cmake` | 3.27.9 (o `/usr/bin/cmake` 3.20.2 é insuficiente) |
| `ninja` | 1.11.1 |
| BLAS | `openblas@0.3.26 threads=openmp` |
| CUDA | 12.4.1 institucional, **externo**, `nvcc 12.4.131` |
| Driver no nó GPU | 550.54.14 (suporta CUDA 12.4) |
| GPUs | 2 × NVIDIA A2, compute capability 8.6 |
| Nós | `cpu`: bartolomeu-dias, vasco-da-gama (64 cpus) · `gpu`: pedro-alvares-cabral (`gres gpu:2`) |

O CUDA 12.9 presente em `/usr/local/cuda-12.9` **não é usado**: é mais novo que o
driver do nó GPU.

## Estrutura

```text
hpc-ia/                    # ambiente Spack do projeto (spack.yaml + spack.lock)
  spack.yaml               # specs, externo CUDA, concretizer
  spack.lock               # concretização (reprodutibilidade)
  .spack-env/view/         # view gerada na ativação
scripts/
  env-common.sh            # ativa o ambiente e exporta o CUDA externo
  build.sh                 # build cmake+ninja
  slurm-common.sh          # preparação comum dos jobs
  submit-all.sh            # submete a matriz de testes
  inspect-cluster.sh       # inventário somente leitura
jobs/                      # cpu-node, gpu-cpu, gpu-one, gpu-two (.sbatch)
src/gemm_bench.cpp         # benchmark CPU (cblas) / GPU / multi-GPU (cuBLAS)
CMakeLists.txt             # build C++17 + CUDA, arch sm_86
TUTORIAL-SPACK.md          # guia de Spack
docs/                      # escopo, roteiro, notas, artigo
slides/                    # minicurso em Reveal.js (index.html + README.md)
reports/                   # resultados e metadados (não versionado)
```

## Spack neste projeto

O `hpc-ia/spack.yaml` fixa quatro specs e declara o CUDA como externo:

```yaml
specs:
- cmake@3.27.9
- ninja@1.11.1
- openblas@0.3.26 threads=openmp
- cuda@12.4.1
```

Como o ambiente funciona na prática:

```mermaid
flowchart LR
  A["hpc-ia/spack.yaml"] --> B["concretize"]
  B --> C["hpc-ia/spack.lock"]
  C --> D["view + scripts/env-common.sh"]
  D --> E["cmake -G Ninja"]
  E --> F["build/gemm_bench"]
  F --> G["srun nos nós"]
```

Pontos que exigem atenção:

- O CUDA externo **não entra na view**; seu prefixo é lido do `spack.lock` por
  `scripts/env-common.sh`, sem chamar `spack spec`.
- `spack spec` **trava em nó de cálculo** (tenta bootstrap/rede). Jobs Slurm não
  podem usá-lo. Detalhes em [`TUTORIAL-SPACK.md`](TUTORIAL-SPACK.md#9-armadilhas-verificadas-neste-cluster).
- Em shell não interativo é obrigatório `source "$(spack location -r)/share/spack/setup-env.sh"`.
- A árvore institucional `/opt/software/spack` é somente leitura e não é alterada.

## Compilar

```bash
./scripts/build.sh                # usa cmake 3.27.9 + ninja do ambiente
```

Equivalente manual (o `nvcc` precisa ser explícito porque o CUDA é externo à view):

```bash
source "$(spack location -r)/share/spack/setup-env.sh"
spack env activate ./hpc-ia
CUDA_PREFIX="$(python3 - <<'PY'
import json
lock = json.load(open("hpc-ia/spack.lock"))
for s in lock["concrete_specs"].values():
    if s.get("name") == "cuda":
        print(s["prefix"] or s["external"]["path"])
        break
PY
)"
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CUDA_COMPILER="$CUDA_PREFIX/bin/nvcc" -DCUDAToolkit_ROOT="$CUDA_PREFIX"
cmake --build build -j
```

Resultado: `build/gemm_bench`, ligado a `libopenblas.so`, `libcudart.so.12` e
`libcublas.so.12` do ambiente.

## Caso de validação: GEMM FP32 no Slurm

Mesmo ambiente, mesmo binário, quatro configurações:

| Configuração | Job | Recurso |
|---|---|---|
| CPU na partição `cpu` | `jobs/cpu-node.sbatch` | 8 cpus, sem GPU |
| CPU no nó GPU | `jobs/gpu-cpu.sbatch` | 8 cpus, sem GPU (referência principal) |
| 1 × A2 | `jobs/gpu-one.sbatch` | `--gres=gpu:1` |
| 2 × A2 | `jobs/gpu-two.sbatch` | `--gres=gpu:2` |

```bash
sbatch jobs/cpu-node.sbatch
sbatch jobs/gpu-cpu.sbatch
sbatch jobs/gpu-one.sbatch
sbatch jobs/gpu-two.sbatch

# ou matriz de tamanhos
N_LIST="2048 4096" REPS=7 ./scripts/submit-all.sh
```

Submeta sempre a partir da raiz do projeto (`SLURM_SUBMIT_DIR`). Cada job grava
`reports/<modo>-<jobid>.csv` e `reports/metadata-<modo>-<jobid>.txt` com nó, job ID,
threads, OpenBLAS, nvcc, driver e UUIDs das GPUs. O binário é compilado uma única
vez e reutilizado pelos jobs seguintes.

Execução direta, apenas em nó alocado:

```bash
./build/gemm_bench --mode cpu --n 4096 --reps 7
./build/gemm_bench --mode gpu --device 0 --n 4096 --reps 7
./build/gemm_bench --mode multi-gpu --n 4096 --reps 7
```

## Resultados medidos (N = 2048, 7 repetições, mediana)

| Configuração | Tempo | GFLOP/s | Speedup vs CPU do nó GPU |
|---|---|---|---|
| CPU `bartolomeu-dias` | 41,49 ms | 414,09 | 1,02× |
| CPU `pedro-alvares-cabral` | 42,36 ms | 405,61 | 1,00× |
| 1 × A2 (kernel) | 6,00 ms | 2.865,16 | 7,06× |
| 2 × A2 (kernel) | 3,01 ms | 5.700,78 | 14,06× |

- Transferências da 1 × A2: H2D 2,60 ms, D2H 1,38 ms, end-to-end 9,98 ms.
- Erro absoluto máximo GPU × CPU: `9,16e-05`.
- Escalonamento 1→2 GPUs: `1,99×` (≈99,5 % de eficiência).
- Escalonamento end-to-end com 1 GPU: `4,24×` (o tempo de transferência reduz o ganho).

Análise completa e limitações: [`docs/artigo/`](docs/artigo/).

## Limitações conhecidas

- Apenas `N = 2048` foi medido com 7 repetições; a matriz `4096/6144/8192` ainda
  não foi executada e depende de memória disponível.
- `vasco-da-gama` não foi medido nesta rodada (nó alocado por terceiros).
- O nó GPU é compartilhado; os números são indicativos e devem ser reexecutados em
  janela controlada.
- Multi-GPU é divisão de linhas dentro de **um** nó, não MPI entre nós.
- Não executar benchmarks pesados no nó de gerenciamento.

## Documentação

| Arquivo | Conteúdo |
|---|---|
| [`TUTORIAL-SPACK.md`](TUTORIAL-SPACK.md) | guia de Spack com diagramas e armadilhas |
| [`docs/escopo.md`](docs/escopo.md) | pergunta experimental, métricas e limites metodológicos |
| [`docs/roteiro.md`](docs/roteiro.md) | procedimento de execução |
| [`docs/spack-notas.md`](docs/spack-notas.md) | decisões de Spack e install tree |
| [`docs/artigo/`](docs/artigo/) | artigo científico com os resultados |
| [`slides/index.html`](slides/index.html) | deck do minicurso (configuração e capítulos) |
| [`slides/README.md`](slides/README.md) | como visualizar, editar e roteiro dos slides |
| [`AGENTS.md`](AGENTS.md) | regras para agentes e colaboradores |
| [`HANDOFF.md`](HANDOFF.md) | estado atual e pendências |

## Licença

Apache License 2.0 — Copyright 2026 William.
