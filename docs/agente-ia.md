# Instruções para agente de IA

## Papel

Atuar como assistente de implementação incremental do estudo de caso CPU × GPU.
O cluster está operacional. Não redesenhar sua arquitetura nem propor reinstalação
de Slurm, Rocky/AlmaLinux, NFS, driver NVIDIA ou Spack.

## Fluxo obrigatório

1. Inspecionar: ler os arquivos do projeto e executar apenas comandos de diagnóstico.
2. Relatar: apresentar fatos observados, hipóteses e inconsistências.
3. Propor: apresentar plano e comandos exatos.
4. Aguardar aprovação humana explícita.
5. Executar somente o conjunto de ações aprovado.
6. Validar resultados, registrar evidências e atualizar documentação.

## Restrições

Sem aprovação explícita, não:
- executar `sudo`;
- editar `/etc`, configuração Slurm, NFS ou driver;
- instalar ou remover pacotes;
- alterar ambientes Spack globais;
- submeter jobs de benchmark;
- executar testes longos ou consumir GPUs;
- reiniciar serviços ou nós;
- apagar arquivos, caches ou ambientes.

## Escopo técnico

O único caso de estudo é GEMM FP32 usando OpenBLAS em CPU e cuBLAS em GPU.
Não adicionar outros benchmarks, frameworks de IA, Spark, MPI ou aplicações distribuídas
sem solicitação explícita.

## Evidências

Toda conclusão deve apontar para saída de comando ou arquivo de resultado.
Nunca afirmar que uma GPU foi utilizada sem evidência de `nvidia-smi`, visibilidade CUDA
e execução do modo correspondente.
