# Roteiro de execução

## Etapa 1 — Confirmar ambiente (somente leitura)

```bash
bash scripts/inspect-cluster.sh | tee reports/cluster-inventory.txt
```

Confirmar:
- Slurm reconhece os três nós;
- partições e nomes corretos;
- GRES reporta as duas A2;
- `nvidia-smi` mostra duas GPUs;
- Spack e módulos institucionais;
- versões e compiladores disponíveis.

## Etapa 2 — Ambiente Spack

O ambiente já está materializado em `hpc-ia/` (registrado como ambiente independente):

```bash
spack env activate ./hpc-ia
spack -e hpc-ia concretize -f
spack -e hpc-ia find
```

O `spack.yaml` fixa `cmake@3.27.9`, `ninja@1.11.1`, `openblas@0.3.26 threads=openmp`
e declara `cuda@12.4.1` como externo em `/opt/software/spack/opt/spack/.../cuda-12.4.1-*`
(instalação institucional, somente leitura). O driver do nó GPU é 550.54.14 (CUDA 12.4).

Verificar instalações externas antes de qualquer instalação. O `install_tree` herdado de
`~/.spack/config.yaml` (`/home/william.vianna/spack`) é usado; a árvore institucional
não é alterada.

## Etapa 3 — Compilação

Compilar no nó de desenvolvimento apropriado ou por job interativo de curta duração,
conforme política local. Não compilar no nó de gerenciamento se houver restrição.

```bash
./scripts/build.sh
```

O script carrega `setup-env.sh`, ativa `hpc-ia`, resolve o prefixo do CUDA externo e
chama o CMake com `-G Ninja -DCMAKE_CUDA_COMPILER=$CUDA_PREFIX/bin/nvcc`.

O projeto configura arquitetura CUDA `86` (Ampere, NVIDIA A2). Validar se o compilador
CUDA disponível aceita essa arquitetura.

## Etapa 4 — CPU em cada nó

```bash
sbatch --nodelist=bartolomeu-dias jobs/cpu-node.sbatch
sbatch --nodelist=vasco-da-gama jobs/cpu-node.sbatch
sbatch jobs/gpu-cpu.sbatch
```

A submissão exige confirmar antes os recursos de CPU e política de partição.

## Etapa 5 — GPU

Depois de confirmar `Gres=gpu:2` (ou configuração equivalente):

```bash
sbatch jobs/gpu-one.sbatch
sbatch jobs/gpu-two.sbatch
```

Se o Slurm usar `--gpus=1/2` em vez de `--gres`, adaptar os scripts à configuração
real. Não presumir que `--gres=gpu:2` funciona apenas porque existem duas placas.

## Etapa 6 — Repetibilidade

Executar primeiro `N=2048`, depois `4096`, e ampliar apenas se houver memória.
Definir `N` e `REPS` no ambiente de submissão:

```bash
sbatch --export=ALL,N=4096,REPS=7 jobs/gpu-one.sbatch
```

Guardar stdout, stderr, inventário e resultados CSV em `reports/`.
Executar jobs em horários comparáveis e evitar concorrência quando possível.

## Etapa 7 — Análise

Para cada configuração, registrar:
- hostname e job ID;
- N, precisão e repetições;
- threads CPU;
- GPU(s) e UUID(s);
- tempo mediano;
- GFLOP/s;
- speedup relativo à CPU do nó GPU;
- transferências e tempo total para GPU;
- erro máximo.

Não usar a reserva de duas GPUs como evidência de aceleração multi-GPU: o modo
`multi-gpu` deve executar trabalho em ambas e o resultado deve ser validado.
