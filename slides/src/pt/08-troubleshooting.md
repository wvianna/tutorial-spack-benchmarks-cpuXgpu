<!-- .slide: class="center" -->

## Capítulo 8

# Troubleshooting

*Todo erro de ambiente tem uma causa rastreável. Leia a mensagem até o fim.*

---

## Armadilhas verificadas neste cluster

| Sintoma | Causa | Solução |
|---|---|---|
| `spack spec` **trava** no nó de cálculo | bootstrap do concretizador tenta rede | nunca chamar em job; ler o prefixo do lock |
| `Additional properties are not allowed ('environment')` | manifesto 0.23 não aceita `spack: environment:` | exportar variáveis no script |
| `Cannot satisfy 'cuda@12.9.0'` | externo com versão diferente do real | alinhar `spec:` e `prefix:` |
| `camelot`/`clingo` ausente | bootstrap sem rede | concretizar no login e versionar o lock |
| `spack find cuda` → *No package matches* | externos não são filtrados por nome | `spack -e <env> find` sem filtro |
| `cblas.h: No such file` | `BLAS::BLAS` não exporta includes | `find_path(CBLAS_INCLUDE_DIR ...)` |
| `Failed to detect a default CUDA architecture` | CMake não acha `nvcc` | `-DCMAKE_CUDA_COMPILER=<prefix>/bin/nvcc` |

---

## `spack spec` trava no nó de cálculo

```text
==> Bootstrapping clingo from pre-built binaries
==> Fetching https://...
^C
```

- O comando tenta baixar o concretizador; o nó não tem saída externa
- Não é lentidão: é espera infinita
- Concretize no login e versione `spack.lock`
- No job, resolva o prefixo lendo o lock

&nbsp;

> Regra prática: em job, só `spack env activate` e `spack find`. Nada que concretize.

---

## Manifesto inválido

```text
==> Error: Additional properties are not allowed
    ('environment' was unexpected)
```

- O formato 0.23 do `spack.yaml` não aceita a chave `environment:`
- Variáveis vão para o script de ambiente, não para o manifesto
- Valide com `spack -e hpc-ia find` antes de submeter

&nbsp;

> Mensagem de schema é literal: leia qual chave sobrou no arquivo.

---

## `Cannot satisfy` com externo

```text
==> Error: Cannot satisfy 'cuda@12.9.0'
```

- O `spec:` declarado não corresponde ao `prefix:` informado
- Ou o prefixo não existe mais em `/opt/software/spack`
- Alinhe os dois campos e reconcretize:

```bash
spack -e hpc-ia concretize -f
spack -e hpc-ia find
```

&nbsp;

> Externo é um par spec+prefixo. Alterar um sem o outro quebra a concretização.

---

## A biblioteca "não existe"

```text
fatal error: cblas.h: No such file or directory
```

- O ambiente não está ativado no job → `spack env status`
- O `CMakeLists.txt` depende de `BLAS::BLAS`, que não exporta includes
- Solução aplicada no projeto:

```cmake
find_path(CBLAS_INCLUDE_DIR cblas.h)
```

&nbsp;

> `find_package(BLAS)` dá a biblioteca, não necessariamente os headers.

---

## CUDA não encontrado pelo CMake

```text
CMake Error: Failed to detect a default CUDA architecture
```

- O `nvcc` está fora da view (CUDA é externo)
- Passe o compilador explicitamente:

```bash
cmake -S . -B build -G Ninja \
  -DCMAKE_CUDA_COMPILER="$CUDA_PREFIX/bin/nvcc" \
  -DCUDAToolkit_ROOT="$CUDA_PREFIX"
```

- `scripts/build.sh` faz isso a partir do prefixo do lock

&nbsp;

> Se `$CUDA_PREFIX` está vazio, o lock não foi lido: rode `source scripts/env-common.sh`.

---

## Receita de depuração

1. `spack --version` — qual Spack está no `PATH`?
2. `spack env status` — o ambiente está ativo?
3. `spack -e hpc-ia find` — as specs batem com o manifesto?
4. `grep -o '"name": "[^"]*"' hpc-ia/spack.lock` — o que foi decidido?
5. `ls hpc-ia/.spack-env/view/include` — o header está visível?
6. `which cmake && cmake --version` — é o da view?
7. Reproduza em shell interativo no nó alocado, com `srun --pty bash`

&nbsp;

> Corrija a causa no script compartilhado, não no job isolado.
