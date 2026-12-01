#!/bin/bash
# Somente leitura: executa no nó onde o script for chamado.
set -u
echo "=== HOST / OS ==="
hostname -f
cat /etc/os-release
uname -a
echo "=== CPU / MEMÓRIA ==="
lscpu
free -h
echo "=== SLURM ==="
sinfo -N -o "%N %P %t %c %m %G"
scontrol show node bartolomeu-dias
scontrol show node vasco-da-gama
scontrol show node pedro-alvares-cabral
scontrol show partition cpu
scontrol show partition gpu
echo "=== SPACK ==="
spack --version
spack find
spack compiler list
spack external list
echo "=== GPU ==="
nvidia-smi -L || true
nvidia-smi --query-gpu=name,uuid,memory.total,driver_version --format=csv || true
echo "=== NFS ==="
findmnt -t nfs,nfs4 || true
