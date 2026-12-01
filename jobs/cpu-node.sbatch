#!/bin/bash
#SBATCH --job-name=gemm-cpu
#SBATCH --partition=cpu
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --time=00:10:00
#SBATCH --output=reports/%x-%j.out
#SBATCH --error=reports/%x-%j.err
# Referência CPU na partição cpu (bartolomeu-dias ou vasco-da-gama).
# Restrinja com: sbatch --nodelist=bartolomeu-dias jobs/cpu-node.sbatch
set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-cpu-${SLURM_JOB_ID}.txt"
srun --ntasks=1 --cpu-bind=cores ./build/gemm_bench \
  --mode cpu --n "${N:-4096}" --reps "${REPS:-7}" \
  | tee "reports/cpu-${SLURM_JOB_ID}.csv"
