<!-- .slide: class="center" -->

## Capítulo 6

# Pacotes externos

*Reutilizar o que a administração já instalou — sem perder o controle do que foi aceito.*

---

## O que é um externo

Um software instalado **fora** do Spack que ele aceita como pronto:

```text
spack.yaml                 concretize              resultado
packages.cuda.externals ──▶ prefixo válido? ──▶ cuda@12.4.1 aceito
                                                  buildable: false
```

- O Spack não compila nem move o pacote
- Ele apenas verifica versão e prefixo
- É o mecanismo usado aqui para o CUDA institucional

&nbsp;

> Externo é uma promessa registrada: "este prefixo atende a esta spec".

---

## A declaração usada neste projeto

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

- `spec:` e `prefix:` descrevem o **mesmo** software
- Divergir versão no `spec` e no `prefix` produz `Cannot satisfy 'cuda@...'`
- `buildable: false` impede qualquer tentativa de compilação

---

## Consequências práticas

1. `spack install` nunca tenta compilar CUDA
2. O externo **não é linkado na view**
3. Ele **não** aparece em `spack find <nome>` nesta versão
4. Aparece em `spack -e <env> find` (sem filtro) com marcador `[e]`

```text
[+] cmake@3.27.9
[e] cuda@12.4.1
[+] ninja@1.11.1
[+] openblas@0.3.26  threads=openmp
```

&nbsp;

> Não espere `nvcc` no `PATH` só por ativar o ambiente: o CUDA está fora da view.

---

## Resolver o prefixo do externo

```bash
# lento e sujeito a rede (evitar em nó de cálculo)
spack -e hpc-ia spec --format '{prefix}' cuda
```

```bash
# robusto e offline — usado por scripts/env-common.sh
python3 - <<'PY'
import json
lock = json.load(open("hpc-ia/spack.lock"))
for s in lock["concrete_specs"].values():
    if s.get("name") == "cuda":
        print(s["prefix"] or s["external"]["path"])
PY
```

&nbsp;

> Ler o lock é determinístico e funciona sem rede. `spack spec` tenta bootstrap e trava no nó.

---

## Descobrir externos

```bash
spack external find --all --not-buildable cmake cuda
spack external list
```

- `find` varre o sistema por softwares conhecidos
- `--not-buildable` já registra a decisão de não compilar
- Rode no nó de login e revise o que foi encontrado

&nbsp;

> Descoberta automática é ponto de partida. O manifesto é a decisão final.

---

## Compatibilidade driver × toolkit

```text
driver 550.54.14 ──suporta até──▶ CUDA 12.4
toolkit 12.4.1   ──exige────────▶ driver >= 12.4
/usr/local/cuda-12.9 ──✗────────▶ excede o driver do nó
```

- O driver define o teto do runtime CUDA
- Um toolkit mais novo não roda: falha em runtime, não na compilação
- Por isso o ambiente fixa **12.4.1**, o toolkit institucional compatível

&nbsp;

> Valide com `nvidia-smi` no nó GPU, não com a versão que está no `PATH` do login.

---

## Quando não usar externo

| Situação | Preferência |
|---|---|
| Software institucional já validado | externo, `buildable: false` |
| Precisa de variante específica | instalar pelo Spack |
| Precisa de versão diferente da institucional | instalar pelo Spack na árvore do usuário |
| Prefixo em NFS compartilhado e estável | externo é aceitável |
| Prefixo só existe no nó de login | **não** declarar externo |

&nbsp;

> Externo sem prefixo visível em todos os nós vira falha intermitente no cluster.
