#!/bin/bash
#SBATCH --job-name=gemm-gpu2
#SBATCH --partition=gpu
#SBATCH --nodelist=pedro-alvares-cabral
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --gres=gpu:2
#SBATCH --time=00:10:00
#SBATCH --output=reports/%x-%j.out
#SBATCH --error=reports/%x-%j.err
# Duas NVIDIA A2 no mesmo nó; ambas precisam ser alocadas pelo Slurm.
set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-gpu2-${SLURM_JOB_ID}.txt"
nvidia-smi -L
srun --ntasks=1 --cpu-bind=cores ./build/gemm_bench \
  --mode multi-gpu --n "${N:-4096}" --reps "${REPS:-7}" \
  | tee "reports/gpu2-${SLURM_JOB_ID}.csv"
