<!-- .slide: class="center" -->

# Spack na Prática

### Do zero ao ambiente reprodutível — validado com GEMM CPU × GPU no Slurm

&nbsp;

William Vianna | Minicurso HPC | 2026

&nbsp;

*Spack 0.23.1 · Rocky Linux 8.9 · CUDA 12.4 · 2× NVIDIA A2*

---

<!-- .slide: class="center" -->

## Agenda

*5 blocos · exposição curta + prática guiada*

| # | Bloco | Tempo |
|---|---|---:|
| 1 | Por que Spack e como o ambiente funciona | 20 min |
| 2 | Conceitos, comandos e ciclo do ambiente | 40 min |
| 3 | Externos, view, lock e reprodutibilidade | 30 min |
| 4 | Estudo de caso: GEMM CPU × GPU | 60 min |
| 5 | Discussão dos resultados e extensões | 20 min |

---

<!-- .slide: class="center" -->

## Pré-requisitos

### O que você precisa saber

&nbsp;

- Acessar o cluster por SSH
- Navegar no terminal Linux (`cd`, `ls`, `cat`, `grep`)
- Compilar um projeto C/C++ com `cmake`
- Noções de Slurm: `sbatch`, `squeue`, `srun`

&nbsp;

> O foco é o **Spack**: como declarar, concretizar, instalar e provar que o ambiente é reprodutível.
