<!-- .slide: class="center" -->

## Capítulo 10

# Referências e cheatsheet

*O que levar para o próximo ambiente.*

---

## Material do repositório

| Arquivo | Uso |
|---|---|
| `TUTORIAL-SPACK.md` | tutorial completo, com diagramas e armadilhas |
| `README.md` | visão do projeto e estado verificado |
| `hpc-ia/spack.yaml` | specs e CUDA externo |
| `hpc-ia/spack.lock` | concretização (reprodutibilidade) |
| `scripts/env-common.sh` | ativação + prefixo do CUDA do lock |
| `scripts/build.sh` | build CMake + Ninja |
| `jobs/*.sbatch` | as quatro configurações |
| `docs/escopo.md` / `docs/roteiro.md` | pergunta experimental e procedimento |
| `docs/artigo/` | análise completa e limitações |

---

## Documentação oficial

- Spack — `https://spack.readthedocs.io/`
- Ambientes — `https://spack.readthedocs.io/en/latest/environments.html`
- Pacotes externos — `https://spack.readthedocs.io/en/latest/build_settings.html#external-packages`
- Tutorial oficial — `https://spack-tutorial.readthedocs.io/`
- CMake — `https://cmake.org/documentation/`
- CUDA Toolkit — `https://docs.nvidia.com/cuda/`

&nbsp;

> Valide a sintaxe contra a versão instalada: `spack --version`. Este deck reflete a **0.23.1**.

---

## Cheatsheet final

| Quero... | Comando |
|---|---|
| Versão e raiz | `spack --version && spack location -r` |
| Compiladores | `spack compiler list` |
| Ativar ambiente | `spack env activate ./hpc-ia` |
| Concretizar | `spack -e hpc-ia concretize -f` |
| Listar specs | `spack -e hpc-ia find` |
| Instalar o que falta | `spack -e hpc-ia install` |
| Prefixo do CUDA | ler `concrete_specs[*].external.path` do lock |
| Build | `./scripts/build.sh` |
| Job CPU / nó GPU | `sbatch jobs/cpu-node.sbatch` / `jobs/gpu-cpu.sbatch` |
| Job 1 / 2 GPUs | `sbatch jobs/gpu-one.sbatch` / `jobs/gpu-two.sbatch` |
| Matriz de testes | `N_LIST="2048 4096" REPS=7 ./scripts/submit-all.sh` |

---

## Próximos passos

- Executar `N = 4096` (e depois 6144/8192) verificando memória
- Medir `vasco-da-gama` em janela exclusiva
- Repetir `N = 2048` sem carga concorrente
- Adicionar end-to-end ao modo multi-GPU
- Calcular teto teórico (roofline) da A2
- Preencher os marcadores do artigo com dados verificados

&nbsp;

> A diferença entre um exercício e um experimento é a **repetibilidade**.

---

<!-- .slide: class="center" -->

# Obrigado!

### Perguntas?

&nbsp;

*Declare a intenção, versione a decisão, execute com evidência.*
