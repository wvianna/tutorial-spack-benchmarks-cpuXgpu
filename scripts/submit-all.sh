#!/usr/bin/env bash
# Submete a matriz de testes Slurm para um ou mais tamanhos N.
# Uso: N_LIST="2048 4096" REPS=7 scripts/submit-all.sh
set -euo pipefail

PROJECT="${PROJECT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
cd "$PROJECT"

REPS="${REPS:-7}"
N_LIST="${N_LIST:-2048 4096}"

for n in $N_LIST; do
  for job in cpu-node gpu-cpu gpu-one gpu-two; do
    sbatch --export=ALL,N="$n",REPS="$REPS" "jobs/${job}.sbatch"
  done
done

echo "Acompanhe com: squeue -u $USER"
echo "Resultados em: $PROJECT/reports/"
