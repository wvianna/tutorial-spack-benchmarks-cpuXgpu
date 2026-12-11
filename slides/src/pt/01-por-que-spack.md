<!-- .slide: class="center" -->

## Capítulo 1

# Por que usar Spack?

*Software científico não é um executável: é um grafo de dependências com variantes.*

---

## O problema sem gerenciador

- "Preciso de OpenBLAS com OpenMP, CMake novo e CUDA 12.4." Onde isso está instalado?
- O sistema tem CMake 3.20.2, mas o projeto exige 3.27.9
- Dois projetos pedem versões incompatíveis da mesma biblioteca
- `module load` de um pacote derruba a variável de outro
- O build funciona na sua conta e falha na do colega

&nbsp;

> Sem registro do que foi escolhido, "funciona aqui" não é uma propriedade do projeto.

---

## O que é Spack

**Gerenciador de pacotes para software científico**

- Instala **várias versões e variantes** da mesma biblioteca, em árvores separadas
- Resolve dependências por *specs* concretizadas e registra o resultado
- Não conflita com o sistema: cada instalação tem prefixo e hash próprios
- É declarativo: você descreve a intenção, ele decide a combinação

&nbsp;

> Ele responde quatro perguntas: **qual versão**, **com quais variantes**, **com qual compilador** e **com quais dependências**.

---

## Como o Spack pensa

```text
spack.yaml            spack.lock             view
(intenção)  ──▶  (decisão)  ──▶  (o que o build vê)  ──▶  binário
versionado       versionado       gerada na ativação
```

| Etapa | Comando | Produto |
|---|---|---|
| Declarar | editar `spack.yaml` | specs raiz |
| Concretizar | `spack concretize` | `spack.lock` |
| Instalar | `spack install` | prefixos no `install_tree` |
| Ativar | `spack env activate` | view + variáveis de ambiente |

&nbsp;

> O `spack.yaml` é o que você quer; o `spack.lock` é o que foi decidido.

---

## Três conceitos bastam para começar

| Conceito | O que é |
|---|---|
| **spec** | Identidade de um pacote: `openblas@0.3.26 threads=openmp %gcc@8.5.0` |
| **concretização** | Escolher versões, variantes, compilador e dependências |
| **view** | Diretório de links simbólicos que reúne tudo o que o ambiente oferece |

&nbsp;

- **Externo**: software instalado fora do Spack que ele aceita como pronto
- **`install_tree`**: raiz onde os pacotes compilados são materializados
- **Hash**: identificação única de uma concretização

---

## As duas árvores deste cluster

```text
/opt/software/spack                  /home/william.vianna/spack
(instalação institucional)           (árvore do usuário)
├── bin/spack         v0.23.1        ├── linux-rocky8-zen/gcc-8.5.0/
├── opt/spack/...     pacotes prontos│   └── cmake, ninja, openblas...
└── share/spack/modules
      somente leitura  ◀── herdado de ~/.spack/config.yaml
```

- A árvore institucional é de terceiros: **nunca escrever nela**
- O `install_tree` do usuário vem de `~/.spack/config.yaml`
- O `spack.yaml` do projeto **não** sobrescreve esse caminho

&nbsp;

> Confundir as duas árvores é o erro que mais gera "permissão negada" e instalação duplicada.

---

## O cluster deste tutorial

| Papel | Nós | Recursos |
|---|---|---|
| Partição `cpu` | `bartolomeu-dias`, `vasco-da-gama` | 64 CPUs por nó |
| Partição `gpu` | `pedro-alvares-cabral` | 8 CPUs + `gres/gpu:2` |
| Gerenciamento | nó de login | editar, concretizar, submeter |

&nbsp;

- Spack **0.23.1** em `/opt/software/spack`
- Compilador registrado: `gcc@8.5.0`
- Ambiente do projeto: `hpc-ia/` (`spack.yaml` + `spack.lock`)

---

## O nó GPU e o CUDA

| Item | Valor |
|---|---|
| GPU | 2× NVIDIA A2 (Ampere, `sm_86`, 15.356 MiB) |
| Driver | 550.54.14 |
| CUDA máximo pelo driver | 12.4 |
| Toolkit adotado | 12.4.1 institucional, **externo**, `nvcc` 12.4.131 |
| Toolkit descartado | `/usr/local/cuda-12.9` (excede o driver) |

&nbsp;

> Toolkit mais novo que o driver não é "melhor": é incompatível. O ambiente fixa o 12.4.1.

---

## Etiqueta de uso

- **Nó de login**: editar, concretizar, instalar, compilar pequeno, submeter
- **Nó de cálculo**: apenas executar o que já foi concretizado
- Nunca rodar `spack spec`, `spack concretize` ou `spack install` em job
- Não escrever em `/opt/software/spack`
- Peça tempo e memória realistas ao Slurm

&nbsp;

> O nó de cálculo não tem saída para a internet: qualquer comando que tente rede **trava**.
