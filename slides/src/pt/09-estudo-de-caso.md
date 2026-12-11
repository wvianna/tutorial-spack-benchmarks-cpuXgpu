<!-- .slide: class="center" -->

## Capítulo 9

# Estudo de caso

## GEMM CPU × GPU como validação do ambiente

*Um único binário, quatro configurações: o ambiente é a variável controlada.*

---

## Sua missão

Provar, **com evidência**, que o ambiente Spack do projeto funciona de ponta a ponta:
compilar uma vez e executar o mesmo binário em CPU, CPU do nó GPU, 1 A2 e 2 A2.

&nbsp;

**Entregáveis**

- Ambiente ativado a partir do `spack.yaml` + `spack.lock` versionados
- Build único com CMake 3.27.9 + Ninja + `nvcc` 12.4.131
- Quatro jobs Slurm com `.out`, `.err` e `metadata-*.txt`
- CSVs de resultado com `N`, `REPS`, mediana, GFLOP/s e erro máximo

&nbsp;

> Não basta "compilou": é preciso provar **com qual ambiente**, **em qual nó** e **com qual resultado**.

---

## O experimento

Multiplicação de duas matrizes densas $N \times N$ em `float` (FP32):

$$
C_{ij} = \sum_{k=0}^{N-1} A_{ik} \, B_{kj}
\qquad
\text{FLOPs} = 2N^3
$$

| Item | CPU | GPU |
|---|---|---|
| Kernel | `cblas_sgemm` (OpenBLAS) | `cublasSgemm` (cuBLAS) |
| Paralelismo | OpenMP via `threads=openmp` | 2 dispositivos no modo multi-GPU |
| Medição | laço cronometrado | kernel + H2D + D2H |
| Validação | referência `double` | comparada com `cblas_sgemm` |

&nbsp;

> O benchmark existe para validar o **ambiente**: mesmo binário, mesma precisão, quatro recursos.

---

## O que já existe no repositório

| Arquivo | Papel |
|---|---|
| `hpc-ia/spack.yaml` | 4 specs + CUDA externo |
| `hpc-ia/spack.lock` | concretização versionada |
| `scripts/env-common.sh` | ativa ambiente e resolve CUDA do lock |
| `scripts/build.sh` | CMake + Ninja, `nvcc` explícito |
| `scripts/slurm-common.sh` | ambiente do job, threads, metadados, build incremental |
| `scripts/submit-all.sh` | matriz `N_LIST` × 4 jobs |
| `jobs/*.sbatch` | `cpu-node`, `gpu-cpu`, `gpu-one`, `gpu-two` |
| `src/gemm_bench.cpp` | CPU, GPU e multi-GPU com validação |

&nbsp;

> Leia os scripts antes de submeter: o job **não** concretiza nada, apenas ativa e executa.

---

## Ambiente de referência

| Item | Valor |
|---|---|
| Cluster | partições `cpu` e `gpu` |
| Nós CPU | `bartolomeu-dias`, `vasco-da-gama` (64 cpus) |
| Nó GPU | `pedro-alvares-cabral` (`gres/gpu:2`) |
| Spack | 0.23.1 · `gcc@8.5.0` |
| Pacotes | `cmake@3.27.9`, `ninja@1.11.1`, `openblas@0.3.26 threads=openmp` |
| CUDA | `12.4.1` externo · `nvcc 12.4.131` |
| Driver | 550.54.14 |
| GPU | 2× NVIDIA A2, `sm_86` |

&nbsp;

> Registre o ambiente no relatório: resultado sem contexto não é evidência.

---

## Passo 0 — prepare o workspace

```bash
ssh sagres

cd ~/spack/env             # ou clone o repositório
pwd
ls hpc-ia/spack.yaml hpc-ia/spack.lock
ls jobs/ scripts/ src/

spack --version
spack -e hpc-ia find
```

- Confirme que manifesto e lock estão presentes
- Confirme as 4 specs, com `cuda` marcado `[e]`
- Não reconcretize sem motivo

---

## Passo 1 — leia antes de rodar

- `spack.yaml`: specs fixadas e `cuda` externo `buildable: false`
- `env-common.sh`: `setup-env.sh`, ativação e prefixo do CUDA lido do lock
- `slurm-common.sh`: valida raiz do projeto, exporta `OMP_*`, grava metadados
- `build.sh`: `-G Ninja -DCMAKE_CUDA_COMPILER=$CUDA_HOME/bin/nvcc`
- `gemm_bench.cpp`: descarta a 1ª repetição, reporta mediana e erro máximo

&nbsp;

**Antes de medir, escreva sua hipótese**

> "Espero que a GPU ganhe; a dúvida é **quanto** e **quanto disso sobrevive às transferências**."

---

## Passo 2 — recursos do job

```bash
#!/bin/bash
#SBATCH --job-name=gemm-gpu1
#SBATCH --partition=gpu
#SBATCH --nodelist=pedro-alvares-cabral
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --gres=gpu:1
#SBATCH --time=00:10:00
#SBATCH --output=reports/%x-%j.out
#SBATCH --error=reports/%x-%j.err
```

- 1 nó, 1 processo, 8 CPUs e 1 GPU
- `--gres=gpu:2` é obrigatório no job de duas GPUs
- Saída e erro em `reports/`, nomeados com o Job ID

---

## Passo 2 — ambiente comum do job

```bash
set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-gpu1-${SLURM_JOB_ID}.txt"

srun --ntasks=1 --cpu-bind=cores ./build/gemm_bench \
  --mode gpu --device 0 --n "${N:-4096}" --reps "${REPS:-7}" \
  | tee "reports/gpu1-${SLURM_JOB_ID}.csv"
```

O `slurm-common.sh` faz, antes de tudo:

- valida que o job foi submetido da raiz (existe `CMakeLists.txt`)
- chama `env-common.sh` (ativar + CUDA do lock)
- exporta `OMP_NUM_THREADS` e `OPENBLAS_NUM_THREADS`
- compila **apenas se** `build/gemm_bench` não existir

---

## Passo 3 — compile uma vez

```bash
./scripts/build.sh
# binário: build/gemm_bench
```

```text
-- The CXX compiler identification is GNU 8.5.0
-- Found CBLAS include: .../view/include
-- The CUDA compiler identification is NVIDIA 12.4.131
-- Build files have been written to: .../build
```

- `cmake` 3.27.9 vem da view, não do sistema
- `nvcc` vem do prefixo do CUDA externo
- Arquitetura CUDA `86` (Ampere, A2)

&nbsp;

> Recompilar entre execuções comparadas invalida a comparação.

---

## Passo 3 — submeta da raiz

```bash
cd ~/spack/env
sbatch jobs/gpu-one.sbatch
# Submitted batch job 26549
```

```bash
# matriz de tamanhos
N_LIST="2048 4096" REPS=7 ./scripts/submit-all.sh
```

&nbsp;

> **Cuidado:** se `CMakeLists.txt` não estiver em `SLURM_SUBMIT_DIR`,
> `slurm-common.sh` aborta com "submeta o job a partir da raiz do projeto".
> Isso é proteção, não defeito.

---

## Passo 4 — monitore

```bash
squeue -u "$USER"

tail -f reports/gemm-gpu1-26549.out
tail -f reports/gemm-gpu1-26549.err

sacct -j 26549 --format=JobID,JobName,State,ExitCode,Elapsed,MaxRSS,AllocCPUS
```

- O `.out` mostra a linha CSV de cada execução
- O `.err` guarda falhas de ativação, build ou CUDA
- `sacct` confirma estado, tempo e memória

&nbsp;

> `CUDA_VISIBLE_DEVICES` vazio no `.out` indica que a GPU não foi alocada.

---

## Passo 5 — os metadados

`reports/metadata-*.txt` registra:

| Campo | Exemplo |
|---|---|
| `job_id` / `job_name` | `26549` / `gemm-gpu1` |
| `node` / `partition` | `pedro-alvares-cabral` / `gpu` |
| `gres` | `gpu:1` |
| `cuda_visible_devices` | `0` |
| `omp_num_threads` / `openblas_num_threads` | `8` / `8` |
| `openblas` | `openblas@0.3.26 threads=openmp` |
| `cuda_prefix` + `nvcc --version` | 12.4.131 |
| `nvidia-smi` | nome, UUID, driver, compute cap |
| `spack` / `date` | 0.23.1 / ISO-8601 |

&nbsp;

> Sem metadados, dois resultados não são comparáveis.

---

## Passo 5 — o que sai do benchmark

```text
mode=cpu,n=2048,reps=7,median_s=0.04149000,gflops=414.09
mode=gpu,n=2048,device=0,reps=7,median_kernel_s=0.00600000,gflops=2865.16,h2d_s=0.00260,d2h_s=0.00138,end_to_end_s=0.00998
max_abs_error=9.16e-05
mode=multi-gpu,n=2048,devices=2,reps=7,median_kernel_s=0.00301000,gflops=5700.78
max_abs_error=9.16e-05
```

- Uma linha por configuração, no formato `chave=valor`
- `max_abs_error` valida a GPU contra `cblas_sgemm`; acima de `0.05` o job retorna 3
- `median_kernel_s` e `end_to_end_s` respondem perguntas diferentes

---

## Resultados de referência — jobs 26547–26550

| Configuração | Tempo | GFLOP/s | Speedup vs CPU do nó GPU |
|---|---:|---:|---:|
| CPU `bartolomeu-dias` | 41,49 ms | 414,09 | 1,02× |
| CPU `pedro-alvares-cabral` | 42,36 ms | 405,61 | 1,00× |
| 1 × A2 (kernel) | 6,00 ms | 2.865,16 | **7,06×** |
| 2 × A2 (kernel) | 3,01 ms | 5.700,78 | **14,06×** |

&nbsp;

*N = 2048, FP32, 7 repetições, mediana; mesmo binário em todas as configurações.*

---

## Como ler os números

- Escalonamento 1→2 GPUs: **1,99×** (≈ 99,5 % de eficiência)
- 1 × A2: H2D 2,60 ms · D2H 1,38 ms · end-to-end **9,98 ms**
- Speedup **end-to-end** com 1 GPU: **4,24×** (não 7,06×)
- Erro absoluto máximo GPU × CPU: `9,16e-05`
- CPU dos dois nós CPU praticamente empata com a do nó GPU

&nbsp;

> A transferência consome ~40 % do tempo end-to-end: o ganho real é menor que o do kernel.

---

## Cuidados de interpretação

- **Kernel ≠ end-to-end**: comparar speedup de kernel com tempo de CPU superestima o ganho
- **Nó compartilhado**: os números são indicativos, não de janela controlada
- **Multi-GPU** é divisão de linhas em um nó: não é MPI e não mede escalonamento entre nós
- **Apenas N = 2048**: sem dispersão entre janelas e sem varredura de tamanhos
- **OpenBLAS é otimizado**; cuBLAS também: ambos são teto prático, não kernel ingênuo
- **CPU do nó GPU** é a referência principal; nós CPU são referências adicionais

&nbsp;

> Um resultado honesto declara o que **não** foi medido.

---

## Desafios de extensão

| Desafio | O que fazer | Aprendizado |
|---|---|---|
| Varrer `N` | `N_LIST="2048 4096" ./scripts/submit-all.sh` | escalabilidade e memória |
| Repetir em janela controlada | job exclusivo no nó GPU | dispersão real |
| Medir `vasco-da-gama` | `sbatch --nodelist=vasco-da-gama` | variação entre nós |
| End-to-end no multi-GPU | instrumentar H2D/D2H no modo 2 GPUs | eficiência honesta |
| Tetos teóricos | roofline da A2 | fração do pico |
| Ambiente alternativo | nova variante de OpenBLAS no manifesto | custo de reconcretizar |
| Carga por memória | STREAM com o mesmo ambiente | outro gargalo |

---

## Roteiro sugerido — 2 horas

| Tempo | Atividade |
|---:|---|
| 0–10 min | SSH, `spack --version`, inventário |
| 10–25 min | Leitura do manifesto, do lock e dos scripts |
| 25–40 min | Ativação, verificação da view e build |
| 40–60 min | Submissão e monitoramento dos 4 jobs |
| 60–80 min | Coleta de metadados e CSVs |
| 80–100 min | Análise e relatório |
| 100–120 min | Apresentação dos grupos |

---

## Critérios de avaliação

| Critério | Peso | Evidência |
|---|---:|---|
| Ambiente reprodutível | 25% | `spack.yaml` + `spack.lock` coerentes |
| Build único e rastreável | 20% | `build/gemm_bench` + log do build |
| Execução nas 4 configurações | 20% | `.out`, `.err`, `metadata-*.txt` |
| Coleta e análise | 25% | CSV, GFLOP/s, speedup, erro |
| Postura experimental | 10% | hipótese, limitações declaradas |

&nbsp;

> A nota máxima exige **evidência**, não apenas conclusão.

---

## Perguntas para discussão

- Por que 2 GPUs dão 1,99× e não 2,00×?
- Por que o speedup cai de 7,06× para 4,24× ao incluir transferências?
- O que muda se o OpenBLAS for recompilado sem `threads=openmp`?
- Por que o CUDA 12.9 do sistema é descartado mesmo sendo mais novo?
- Qual o custo real de reconcretizar com uma variante diferente?
- Como provar que o binário executado veio do ambiente declarado?

&nbsp;

> Discuta com números: cada afirmação deve apontar para uma linha do CSV ou do metadado.

---

<!-- .slide: class="center" -->

## Mãos à obra

### Ative o ambiente e submeta o primeiro job

```bash
spack env activate ./hpc-ia
./scripts/build.sh
sbatch jobs/gpu-one.sbatch
squeue -u "$USER"
```

&nbsp;

*O ambiente está declarado. A evidência, ainda não.*
