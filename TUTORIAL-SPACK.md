# Tutorial de Spack — do zero ao ambiente reprodutível

> Guia objetivo para usar o Spack neste cluster (Rocky Linux 8.9, Spack 0.23.1).
> Todos os comandos foram executados e verificados no ambiente deste projeto.

---

## 1. O que é Spack e qual problema ele resolve

Spack é um gerenciador de pacotes para software científico. Ele instala **várias
versões e variantes** da mesma biblioteca ao mesmo tempo, em árvores separadas, e
resolve dependências por *specs* concretizadas.

```mermaid
flowchart LR
    A["spack.yaml<br/>(o que você quer)"] -->|concretize| B["spack.lock<br/>(o que foi decidido)"]
    B -->|install| C["install_tree<br/>(onde está instalado)"]
    C -->|activate| D["view + variáveis<br/>(o que seu build vê)"]
    D --> E["cmake / ninja / make"]
    E --> F["binário"]
```

Três conceitos bastam para começar:

| Conceito | O que é |
|---|---|
| **spec** | Identidade de um pacote: `openblas@0.3.26 threads=openmp %gcc@8.5.0` |
| **concretização** | Processo de escolher versões, variantes, compilador e dependências |
| **view** | Diretório com links simbólicos que reúne tudo o que o ambiente oferece |

---

## 2. Instalação neste cluster: duas árvores, papéis diferentes

```mermaid
flowchart TB
    subgraph INST["Instalação institucional — /opt/software/spack"]
        I1["bin/spack<br/>v0.23.1"]
        I2["opt/spack/...<br/>pacotes prontos (cuda-12.4.1, cmake, blas...)"]
        I3["share/spack/modules<br/>módulos (module load)"]
    end
    subgraph USER["Árvore do usuário — /home/william.vianna/spack"]
        U1["~/.spack/config.yaml<br/>install_tree, build_jobs, source_cache"]
        U2["linux-rocky8-zen/gcc-8.5.0/<br/>pacotes que o usuário instala"]
    end
    I1 --> U2
    INST -. somente leitura .-> USER
```

Verificação rápida:

```bash
spack --version                  # 0.23.1
spack location -r                # /opt/software/spack
spack compiler list              # gcc@8.5.0 (único compilador registrado)
cat ~/.spack/config.yaml
```

Regra de ouro: **nunca escrever em `/opt/software/spack`**. O `install_tree` do
usuário é herdado de `~/.spack/config.yaml` e não deve ser sobrescrito pelo
`spack.yaml` do projeto.

---

## 3. Ambiente por diretório: o fluxo de trabalho

Ambientes de projeto ficam no próprio repositório e são versionáveis.

```mermaid
stateDiagram-v2
    [*] --> Manifesto: escrever spack.yaml
    Manifesto --> Concretizado: spack concretize -f
    Concretizado --> Instalado: spack install
    Instalado --> Ativo: spack env activate
    Ativo --> Build: cmake && cmake --build
    Build --> [*]
```

### 3.1 Criar

```bash
spack env create -d ./hpc-ia     # renomeia o spack.yaml existente se preciso
```

Um ambiente por diretório **não aparece** em `spack env list`; ele é referenciado
pelo caminho ou por `-e`:

```bash
spack env activate ./hpc-ia
spack -e ./hpc-ia find
```

### 3.2 Concretizar

```bash
spack -e hpc-ia concretize -f
spack -e hpc-ia find
```

Saída típica (o marcador `[e]` indica pacote externo):

```text
==> In environment /home/william.vianna/spack/env/hpc-ia
==> 4 root specs
[+] cmake@3.27.9
[e] cuda@12.4.1
[+] ninja@1.11.1
[+] openblas@0.3.26  threads=openmp
```

Se todos os pacotes já existirem (na árvore do usuário ou como externos),
`spack install` não compila nada.

### 3.3 Ativar

```bash
spack env activate ./hpc-ia
spack env status
spack env deactivate
```

Em **shell não interativo** (dentro de um job Slurm), é obrigatório carregar as
funções do Spack antes:

```bash
source "$(spack location -r)/share/spack/setup-env.sh"
spack env activate "$PWD/hpc-ia"
```

---

## 4. Sintaxe de especificação

```text
nome@versão%compilador +variante -variante outra=valor arquitetura=...
```

| Exemplo | Significado |
|---|---|
| `cmake@3.27.9` | versão exata |
| `openblas threads=openmp` | variante multi-valor |
| `cuda@12.4.1` | externo declarado em `packages:` |
| `openblas@0.3.26%gcc@8.5.0` | força o compilador |
| `cuda@12.4.1~allow-unsupported-compilers` | desliga variante booleana |

Consultar antes de fixar:

```bash
spack info openblas      # versões, variantes, dependências
spack info cuda
spack list 'py-*'        # busca por nome
```

---

## 5. Pacotes externos: reutilizar o que já existe

Um externo é um software instalado fora do controle do Spack que ele aceita como
pronto. É o mecanismo usado aqui para o CUDA institucional.

```mermaid
flowchart LR
    Y["spack.yaml<br/>packages.cuda.externals"] --> C["concretize"]
    C --> D{"prefixo válido?"}
    D -->|sim| E["cuda@12.4.1 aceito<br/>buildable: false"]
    D -->|não| F["erro: cannot satisfy<br/>cuda@..."]
    E --> G["cuda NÃO entra na view"]
```

Declaração usada neste projeto:

```yaml
spack:
  specs:
  - cuda@12.4.1
  packages:
    cuda:
      externals:
      - spec: cuda@12.4.1
        prefix: /opt/software/spack/opt/spack/linux-rocky8-zen/gcc-8.5.0/cuda-12.4.1-keiif6ssnp6ie2fldnbjbhuh2j55isb7
      buildable: false
```

Consequências práticas:

1. `spack install` nunca tenta compilar CUDA.
2. O externo **não é linkado na view** e não aparece em `spack find <nome>` nesta
   versão — ele aparece em `spack -e <env> find` (sem filtro) com marcador `[e]`.
3. O prefixo precisa ser obtido por outro caminho:

```bash
# lento e sujeito a rede (evitar em nó de cálculo)
spack -e hpc-ia spec --format '{prefix}' cuda

# robusto e offline — usado por scripts/env-common.sh
python3 - <<'PY'
import json
lock = json.load(open("hpc-ia/spack.lock"))
for s in lock["concrete_specs"].values():
    if s.get("name") == "cuda":
        print(s["prefix"] or s["external"]["path"])
PY
```

Descoberta automática de externos (útil antes de compilar):

```bash
spack external find --all --not-buildable cmake cuda
```

---

## 6. Correspondência driver × toolkit CUDA

```mermaid
flowchart LR
    D["driver 550.54.14<br/>(nó GPU)"] -->|suporta até| C1["CUDA 12.4"]
    T["toolkit 12.4.1<br/>(instalado)"] -->|exige driver >=| C1
    T -. incompatível .-> C2["CUDA 12.9 do /usr/local"]
```

O toolkit instalado em `/usr/local/cuda-12.9` é **mais novo** que o driver do nó
GPU e não é usado. O ambiente fixa o CUDA 12.4.1 institucional, compatível com o
driver 550.54.14.

Verificação:

```bash
sinfo -N -o "%N %P %t %c %m %G"
srun --partition=gpu --gres=gpu:1 -n1 -c1 -t 5 nvidia-smi --query-gpu=name,driver_version,compute_cap --format=csv
```

---

## 7. View, lock e reprodutibilidade

**View** (`hpc-ia/.spack-env/view/`) reúne `bin/`, `include/`, `lib/` dos pacotes
do ambiente. É o que compiladores e `pkg-config` enxergam após a ativação.

**`spack.lock`** registra a concretização: versões, variantes, hashes e
dependências. É o artefato de reprodutibilidade — deve ser versionado junto com o
`spack.yaml`.

```mermaid
flowchart TB
    A["spack.yaml<br/>(intenção, versionado)"] --> B["spack.lock<br/>(decisão, versionado)"]
    B --> C["mesma concretização<br/>em qualquer nó"]
    C --> D["mesmos resultados"]
```

Reproduzir em outra máquina:

```bash
spack env create -d ./hpc-ia      # com spack.yaml e spack.lock presentes
spack -e hpc-ia install           # materializa o que faltar
```

Recriar do zero (descarta decisões):

```bash
spack -e hpc-ia concretize -f
```

---

## 8. Módulos e compiladores

```bash
module avail cmake                # módulos gerados pela instalação institucional
module load openblas/0.3.28-gcc-8.5.0-4evamq5
spack compiler list               # compiladores sob controle do Spack
spack compiler find /usr/bin      # registrar compilador externo
spack find --loaded               # specs carregadas por módulos
```

Preferir ambiente de projeto. Módulos são úteis quando o software é fornecido
pela administração e não precisa de variantes específicas.

---

## 9. Armadilhas verificadas neste cluster

| Sintoma | Causa | Solução |
|---|---|---|
| `spack spec` **trava** no nó de cálculo | Spack tenta baixar o concretizador/rede; nós não têm saída externa | nunca chamar `spack spec` em job; ler o prefixo do `spack.lock` |
| `Additional properties are not allowed ('environment' was unexpected)` | manifesto 0.23 não aceita `spack: environment:` | exportar variáveis no script, não no `spack.yaml` |
| `Cannot satisfy 'cuda@12.9.0'` | externo declarado com versão diferente do real | alinhar `spec:` e `prefix:` ao inventário |
| `camelot`/`clingo` ausente | bootstrap do concretizador sem rede | concretizar no nó de login e versionar `spack.lock` |
| `spack find cuda` → *No package matches* | externos não são retornados por filtro de nome | usar `spack -e <env> find` sem filtro |
| `cblas.h: No such file` | `BLAS::BLAS` não exporta include dirs | `find_path(CBLAS_INCLUDE_DIR ...)` no CMake |
| `Failed to detect a default CUDA architecture` | CMake não encontra `nvcc` no PATH | `-DCMAKE_CUDA_COMPILER=<prefix>/bin/nvcc` |

---

## 10. Spack dentro de um job Slurm

```mermaid
sequenceDiagram
    participant U as Usuário (login)
    participant S as Slurm
    participant N as Nó de cálculo
    U->>S: sbatch jobs/gpu-one.sbatch
    S->>N: aloca nó + GRES
    N->>N: source setup-env.sh
    N->>N: spack env activate hpc-ia
    N->>N: exporta CUDA do spack.lock
    N->>N: srun ./build/gemm_bench
    N-->>U: reports/*.csv + metadata-*.txt
```

Padrão mínimo e seguro:

```bash
set -euo pipefail
source "$(spack location -r)/share/spack/setup-env.sh"
spack env activate "$SLURM_SUBMIT_DIR/hpc-ia"
# NÃO usar spack spec aqui: o nó pode não ter rede.
export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK}"
srun ./build/gemm_bench --mode cpu --n 4096 --reps 7
```

---

## 11. Checklist rápido

```bash
# 1. Identidade e compiladores
spack --version && spack compiler list

# 2. Ambiente
spack env activate ./hpc-ia && spack env status

# 3. Concretização coerente
spack -e hpc-ia find

# 4. Dependências realmente visíveis
ls hpc-ia/.spack-env/view/include | head
ls hpc-ia/.spack-env/view/lib | head

# 5. Build
./scripts/build.sh

# 6. Execução controlada
sbatch jobs/cpu-node.sbatch
```

---

## 12. Comandos deste projeto

| Ação | Comando |
|---|---|
| Ativar ambiente | `spack env activate ./hpc-ia` |
| Concretizar | `spack -e hpc-ia concretize -f` |
| Listar specs | `spack -e hpc-ia find` |
| Compilar | `./scripts/build.sh` |
| Job CPU | `sbatch jobs/cpu-node.sbatch` |
| Job CPU no nó GPU | `sbatch jobs/gpu-cpu.sbatch` |
| Job 1 GPU | `sbatch jobs/gpu-one.sbatch` |
| Job 2 GPUs | `sbatch jobs/gpu-two.sbatch` |
| Matriz de testes | `N_LIST="2048 4096" REPS=7 ./scripts/submit-all.sh` |

---

## 13. Referências de consulta

- Documentação oficial: <https://spack.readthedocs.io/>
- Ambientes: <https://spack.readthedocs.io/en/latest/environments.html>
- Pacotes externos: <https://spack.readthedocs.io/en/latest/build_settings.html#external-packages>
- Tutorial oficial: <https://spack-tutorial.readthedocs.io/>

> Valide comandos contra a versão instalada (`spack --version`). A sintaxe muda
> entre releases; este tutorial reflete a **0.23.1**.
