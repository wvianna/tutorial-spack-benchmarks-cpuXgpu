<!-- .slide: class="center" -->

## Capítulo 7

# View, lock e reprodutibilidade

*A diferença entre um teste e um experimento é a reprodutibilidade.*

---

## A view por dentro

```text
hpc-ia/.spack-env/view/
├── bin/
│   ├── cmake -> /home/william.vianna/spack/.../cmake-3.27.9-.../bin/cmake
│   └── ninja -> /home/william.vianna/spack/.../ninja-1.11.1-.../bin/ninja
├── include/
│   └── cblas.h -> ...
└── lib/
    └── libopenblas.so -> ...
```

- Reúne o que o ambiente oferece em um prefixo único
- Links simbólicos, não cópias
- Gerada/atualizada na ativação
- **Não versionar**: é derivada do lock

---

## O que o `spack.lock` registra

| Campo | Exemplo |
|---|---|
| Versões | `openblas@0.3.26`, `cuda@12.4.1` |
| Variantes | `threads=openmp` |
| Compilador | `gcc@8.5.0` |
| Hash | `keiif6ss...` |
| Dependências | grafo completo |
| Externos | `external.path` |
| Plataforma | `linux-rocky8-zen` |

&nbsp;

> O lock é o artefato de reprodutibilidade. Sem ele, "mesmo ambiente" é uma opinião.

---

## O que versionar

| Arquivo | Versionar? | Motivo |
|---|---|---|
| `hpc-ia/spack.yaml` | **Sim** | intenção do ambiente |
| `hpc-ia/spack.lock` | **Sim** | decisão concretizada |
| `hpc-ia/.spack-env/` | Não | derivado do lock |
| `build/` | Não | artefato de compilação |
| `reports/` | Não | saída de execução |
| `~/.spack/config.yaml` | Documentar | define o `install_tree` |

&nbsp;

> Quem clona o repositório recebe `spack.yaml` + `spack.lock` e reconstruí o resto.

---

## Reproduzir em outra máquina

```bash
spack env create -d ./hpc-ia     # com spack.yaml e spack.lock presentes
spack -e hpc-ia install          # materializa o que faltar
./scripts/build.sh
```

- O lock evita reconcretizar: mesmas versões e variantes
- `install` só compila o que não existe na árvore local
- Externos precisam existir no mesmo prefixo

&nbsp;

> Se o prefixo externo não existir no outro cluster, ajuste `spec`+`prefix` e reconcretize.

---

## Recriar do zero

```bash
spack -e hpc-ia concretize -f    # descarta decisões anteriores
spack -e hpc-ia find
```

- Use quando mudar uma spec, uma variante ou um externo
- Gera um novo `spack.lock`: **revise o diff** antes de commitar
- Mudança de lock pode mudar o binário e, portanto, os resultados

&nbsp;

> Reconcretizar é uma mudança de experimento. Registre o motivo.

---

## Limites da reprodutibilidade

- O lock fixa o que o Spack controla; **não** fixa driver, kernel ou hardware
- `install_tree` diferente exige recompilar, não reutilizar binário
- Externo só continua válido enquanto o prefixo existir
- `-march=native` amarra o binário à arquitetura da CPU que compilou
- Nó compartilhado introduz variabilidade que nenhum lock resolve

&nbsp;

> Reprodutibilidade de ambiente não é reprodutibilidade de medição: as duas precisam ser declaradas.
