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
# Uma NVIDIA A2 (compute capability 8.6) em pedro-alvares-cabral.
set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-gpu1-${SLURM_JOB_ID}.txt"
nvidia-smi -L
srun --ntasks=1 --cpu-bind=cores ./build/gemm_bench \
  --mode gpu --device 0 --n "${N:-4096}" --reps "${REPS:-7}" \
  | tee "reports/gpu1-${SLURM_JOB_ID}.csv"
