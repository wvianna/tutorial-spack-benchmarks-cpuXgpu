<!-- .slide: class="center" -->

## Capítulo 3

# Conceitos fundamentais

*Declarar um ambiente é descrever intenção. O Spack transforma isso em uma decisão reproduzível.*

---

## Vocabulário mínimo

| Termo | Significado |
|---|---|
| **spec** | Identidade de um pacote: nome, versão, variantes, compilador |
| **concretização** | Resolver a spec em versões e dependências exatas |
| **hash** | Identificador único da concretização de um pacote |
| **ambiente** | Conjunto de specs raiz + configuração, definido por um diretório |
| **view** | Árvore de links simbólicos com o que o ambiente oferece |
| **externo** | Pacote já instalado fora do Spack, aceito como pronto |
| **`install_tree`** | Raiz onde o Spack materializa os pacotes |
| **variante** | Opção de build: `threads=openmp`, `+shared`, `~cuda` |

---

## Anatomia de uma spec

```text
openblas@0.3.26 threads=openmp %gcc@8.5.0 arch=linux-rocky8-zen
   │        │         │              │                    │
 nome    versão   variantes     compilador        plataforma
```

| Exemplo | Significado |
|---|---|
| `cmake@3.27.9` | versão exata |
| `openblas threads=openmp` | variante multi-valor |
| `cuda@12.4.1` | externo declarado em `packages:` |
| `openblas@0.3.26%gcc@8.5.0` | força o compilador |
| `cuda@12.4.1~allow-unsupported-compilers` | desliga variante booleana |

&nbsp;

> Sem versão fixada, a spec é uma pergunta — e a resposta muda quando o repositório do Spack muda.

---

## O que a concretização decide

```text
spec raiz            concretização                  hash
openblas@0.3.26  ──▶  versão + variantes      ──▶  abc123...
threads=openmp        compilador
                      dependências (BLAS, gfortran...)
                      externos aceitos
```

- Versões de **todas** as dependências, não só da raiz
- Qual compilador compila cada nó do grafo
- Quais dependências são externas (`[e]`) e quais serão compiladas
- O resultado vai para o `spack.lock`

&nbsp;

> Concretizar é barato; compilar não. Faça a concretização no nó de login e versione o lock.

---

## O que é uma view

```text
hpc-ia/.spack-env/view/
├── bin/        → symlinks para cmake, ninja...
├── include/    → cblas.h, ...
└── lib/        → libopenblas.so, ...
```

- É o "prefixo único" que compiladores e `pkg-config` enxergam
- Não é cópia: são **links simbólicos** para os prefixos reais
- Existe apenas enquanto o ambiente está ativado
- **Externos não entram na view** por padrão

&nbsp;

> A view é conveniência, não a fonte da verdade. A verdade está no `spack.lock`.

---

## O que o Spack exporta ao ativar

| Variável | Efeito |
|---|---|
| `PATH` | `view/bin` na frente |
| `LIBRARY_PATH`, `LD_LIBRARY_PATH` | bibliotecas da view |
| `CPATH`, `CMAKE_PREFIX_PATH` | headers e prefixos para o CMake |
| `PKG_CONFIG_PATH` | descoberta por `pkg-config` |
| `SPACK_ENV` | ambiente ativo |

&nbsp;

- Por isso a ativação muda o build **sem** editar o `CMakeLists.txt`
- O CUDA externo fica fora da view: seu prefixo é resolvido pelo script do projeto

---

## Ciclo de vida do ambiente

```text
declarar ──▶ concretizar ──▶ instalar ──▶ ativar ──▶ build ──▶ executar
spack.yaml   concretize -f   install     activate    cmake      srun/sbatch
                 │                          │
                 ▼                          ▼
             spack.lock                  view + env
```

| Estado do ambiente | Leitura prática |
|---|---|
| Sem lock | Só existe a intenção |
| Com lock, sem install | Decisão tomada, pacotes ainda ausentes |
| Instalado, não ativado | Pacotes no `install_tree`, build não os vê |
| Ativado | View e variáveis em vigor |

---

## Pedir vs obter

| Você escreve | O Spack garante | O Spack **não** garante |
|---|---|---|
| `cmake@3.27.9` | essa versão, ou erro | que o CMake do sistema seja ignorado pelo seu `PATH` |
| `openblas threads=openmp` | variante OpenMP | que seu programa defina `OMP_NUM_THREADS` |
| `cuda@12.4.1` externo | prefixo válido | que o driver do nó a suporte |
| `view: true` | view criada na ativação | que você ativou o ambiente no job |

&nbsp;

> A maior parte dos "erros de Spack" é ambiente não ativado ou variável não exportada.
