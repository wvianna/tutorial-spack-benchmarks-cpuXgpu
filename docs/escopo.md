# Especificação do estudo de caso

## 1. Pergunta experimental

Para multiplicação de matrizes densas FP32, qual é o desempenho relativo de:
- CPU dos nós da partição CPU;
- CPU do próprio nó GPU;
- uma NVIDIA A2;
- duas NVIDIA A2 no mesmo nó?

A comparação principal é CPU do nó GPU versus uma GPU e duas GPUs no mesmo nó.
Os nós CPU entram como referências adicionais, não como comparação perfeitamente
controlada entre arquiteturas.

## 2. Caso de uso único

Operação GEMM: `C = A × B`, com matrizes quadradas de ponto flutuante FP32.
CPU: OpenBLAS (`cblas_sgemm`).
GPU: CUDA/cuBLAS (`cublasSgemm`).

O modo multi-GPU divide as linhas de A e C entre os dois dispositivos visíveis.
Não é MPI, não é execução distribuída entre nós e não é benchmark de Spark.

## 3. Recursos conhecidos

| Papel | Nó |
|---|---|
| CPU 1 | `bartolomeu-dias` |
| CPU 2 | `vasco-da-gama` |
| GPU | `pedro-alvares-cabral` |
| Gerenciamento | hostname pendente |

Slurm e cluster são considerados já montados e funcionais. Não fazem parte do escopo
instalação, provisionamento, configuração de rede, NFS, drivers ou escalonador.

## 4. Variáveis controladas

- mesmo `N` e FP32 em todas as execuções;
- mesma versão do código e do ambiente Spack;
- sete repetições medidas, descartando a primeira como aquecimento;
- mediana dos tempos medidos;
- CPU com número de threads explicitamente fixado;
- mesma política de exclusividade/compartilhamento definida pelo cluster;
- registrar nó, job ID, CPUs, GPU UUID, driver, CUDA e versões Spack.

Executar uma matriz de tamanhos, por exemplo `N=2048,4096,6144,8192`, somente
após verificar memória disponível. Começar em `N=2048`.

## 5. Métricas

- tempo de cálculo (CPU ou kernel GPU);
- GFLOP/s = `2*N^3 / tempo_segundos / 1e9`;
- speedup GPU/CPU = tempo CPU de referência / tempo GPU;
- GPU: tempo de transferência H2D e D2H e tempo end-to-end;
- erro absoluto máximo entre resultado GPU e referência CPU.

O tempo de kernel e o tempo end-to-end não são intercambiáveis. Reportar ambos.

## 6. Limitações metodológicas

- CPU do nó GPU e GPUs compartilham o mesmo nó, mas o uso de CPU não representa
  necessariamente a melhor CPU da partição.
- A comparação de dois nós CPU separados não representa uma execução paralela de
  CPU distribuída; cada job mede um nó por vez.
- Multi-GPU mede duas GPUs dentro de um único nó e exige que ambas sejam alocadas
  pelo Slurm e visíveis ao processo.
- Não comparar tempos obtidos sob carga concorrente sem registrar essa condição.
- O resultado depende da dimensão, memória, clocks, BLAS, driver, CUDA e afinidade.
