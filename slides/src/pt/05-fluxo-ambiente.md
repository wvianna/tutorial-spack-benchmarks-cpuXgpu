<!-- .slide: class="center" -->

## Capítulo 5

# O fluxo do ambiente de projeto

*Um ambiente é um diretório versionado — não uma sequência de `module load`.*

---

## Passo 1 — declarar

O manifesto do projeto, `hpc-ia/spack.yaml`:

```yaml
spack:
  specs:
  - cmake@3.27.9
  - ninja@1.11.1
  - openblas@0.3.26 threads=openmp
  - cuda@12.4.1
  view: true
  concretizer:
    unify: true
  packages:
    cuda:
      externals:
      - spec: cuda@12.4.1
        prefix: /opt/software/spack/opt/spack/.../cuda-12.4.1-...
      buildable: false
```

- `unify: true` força uma única versão por dependência no ambiente
- `view: true` cria `.spack-env/view/` na ativação
- `install_tree` **omitido de propósito**: herda `~/.spack/config.yaml`

---

## Passo 2 — criar e concretizar

```bash
spack env create -d ./hpc-ia     # com spack.yaml no diretório
spack -e hpc-ia concretize -f
spack -e hpc-ia find
```

```text
==> In environment /home/william.vianna/spack/env/hpc-ia
==> 4 root specs
[+] cmake@3.27.9
[e] cuda@12.4.1
[+] ninja@1.11.1
[+] openblas@0.3.26  threads=openmp
```

&nbsp;

> `concretize -f` reescreve o `spack.lock`. Só faça isso quando quiser mudar a decisão.

---

## Passo 3 — instalar

```bash
spack -e hpc-ia install
```

- Materializa no `install_tree` do usuário (`/home/william.vianna/spack`)
- Se os pacotes já existem, informa e não recompila
- Externos (`buildable: false`) nunca são compilados
- Nunca escreve em `/opt/software/spack`

&nbsp;

> Instalar no nó de login é aceitável para pacotes pequenos; para builds longos, use um job interativo.

---

## Passo 4 — ativar

```bash
spack env activate ./hpc-ia
spack env status
spack env deactivate
```

- Em shell interativo, a ativação já carrega as funções do Spack
- A view aparece em `hpc-ia/.spack-env/view/`
- `deactivate` recolhe `PATH` e `CMAKE_PREFIX_PATH`

&nbsp;

> `spack env status` é o primeiro comando a rodar quando "não acha a biblioteca".

---

## Passo 5 — shell não interativo

Dentro de um job, as funções não estão carregadas:

```bash
set -euo pipefail
source "$(spack location -r)/share/spack/setup-env.sh"
spack env activate "$SLURM_SUBMIT_DIR/hpc-ia"
spack env status
```

- Sem `setup-env.sh`, `spack env activate` falha ou não altera o shell
- Use caminho absoluto derivado de `SLURM_SUBMIT_DIR`
- **Não** chame `spack spec` nem `spack install` aqui: o nó pode não ter rede

---

## Passo 6 — verificar a view

```bash
ls hpc-ia/.spack-env/view/include | head
ls hpc-ia/.spack-env/view/lib | head
which cmake ninja
cmake --version
```

```text
==> view: hpc-ia/.spack-env/view
bin/  include/  lib/  share/
```

- `cmake --version` deve ser **3.27.9**, não o 3.20.2 do sistema
- `cblas.h` deve estar em `include/`
- `libopenblas.so` deve estar em `lib/`

&nbsp;

> Se o `PATH` mostra o CMake do sistema, a ativação não aconteceu.

---

## Checklist do ambiente

- [ ] `spack.yaml` versionado, sem `install_tree` apontando para `/opt`
- [ ] `spack.lock` versionado junto
- [ ] `spack -e hpc-ia find` coerente com o manifesto
- [ ] `cmake --version` = 3.27.9
- [ ] `cblas.h` e `libopenblas.so` visíveis na view
- [ ] CUDA resolvido do lock, não de `spack spec`
- [ ] `.spack-env/`, `build/` e `reports/` fora do controle de versão

&nbsp;

> Ambiente pronto é aquele em que outra pessoa reproduz o build sem perguntas.
