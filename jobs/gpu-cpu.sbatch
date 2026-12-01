#!/bin/bash
#SBATCH --job-name=gemm-gpu-cpu
#SBATCH --partition=gpu
#SBATCH --nodelist=pedro-alvares-cabral
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --time=00:10:00
#SBATCH --output=reports/%x-%j.out
#SBATCH --error=reports/%x-%j.err
# Referência CPU no próprio nó GPU, sem alocar GPU (comparação principal).
set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-gpu-node-cpu-${SLURM_JOB_ID}.txt"
srun --ntasks=1 --cpu-bind=cores ./build/gemm_bench \
  --mode cpu --n "${N:-4096}" --reps "${REPS:-7}" \
  | tee "reports/gpu-node-cpu-${SLURM_JOB_ID}.csv"
