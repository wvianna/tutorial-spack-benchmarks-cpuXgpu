<!-- .slide: class="center" -->

## Capítulo 4

# Comandos básicos

*Cinco comandos resolvem 90% do dia a dia: version, find, info, env, concretize.*

---

## Identidade e compiladores

```bash
spack --version
spack location -r
spack compiler list
spack compiler find /usr/bin
```

```text
==> Available compilers
-- gcc rocky8-x86_64 -----------------------------------------
gcc@8.5.0  gcc@8.5.0  /usr/bin/gcc
```

- `spack location -r` evita caminhos hard-coded em scripts
- `compiler list` mostra o que o Spack pode usar
- `compiler find` registra um compilador externo novo

---

## Consultar antes de fixar

```bash
spack list 'py-*'          # busca por nome
spack info openblas        # versões, variantes, dependências
spack info cuda
spack find                 # pacotes instalados
spack find --loaded        # specs carregadas por módulos
```

```text
-- linux-rocky8-zen / gcc@8.5.0 --------------------------------
openblas@0.3.26  cmake@3.27.9  ninja@1.11.1
```

- `spack info` responde "essa variante existe nesta versão?"
- `spack find` só mostra o que **já está instalado**

&nbsp;

> Fixe versões depois de consultar; fixar no chute gera `Cannot satisfy` na concretização.

---

## Ambientes por diretório

```bash
spack env create -d ./hpc-ia
spack env activate ./hpc-ia
spack env status
spack env deactivate
```

- Ambiente por diretório **não aparece** em `spack env list`
- Ele é referenciado pelo caminho ou por `-e`:

```bash
spack -e hpc-ia find
spack -e ./hpc-ia concretize -f
```

&nbsp;

> `-e <caminho>` funciona sem ativar: é o que os scripts devem usar.

---

## Concretizar e instalar

```bash
spack -e hpc-ia concretize -f
spack -e hpc-ia find
spack -e hpc-ia install
```

```text
==> In environment /home/william.vianna/spack/env/hpc-ia
==> 4 root specs
[+] cmake@3.27.9
[e] cuda@12.4.1
[+] ninja@1.11.1
[+] openblas@0.3.26  threads=openmp
```

- `[+]` já instalado · `[e]` externo
- `-f` força reconcretizar (descarta decisões anteriores)
- Se tudo já existe, `install` não compila nada

---

## Externos e módulos

```bash
spack external find --all --not-buildable cmake cuda
spack -e hpc-ia find cuda          # cuidado: pode não retornar externos
spack -e hpc-ia find              # sem filtro: mostra [e]

module avail cmake
module load openblas/0.3.28-gcc-8.5.0-4evamq5
spack find --loaded
```

- `external find` descobre softwares já instalados no sistema
- Módulos são gerados pela instalação institucional
- Prefira ambiente de projeto quando precisar de variantes específicas

---

## Cheatsheet

| Quero... | Comando |
|---|---|
| Ver versão e raiz | `spack --version && spack location -r` |
| Ver compiladores | `spack compiler list` |
| Inspecionar um pacote | `spack info <pacote>` |
| Ativar ambiente | `spack env activate ./hpc-ia` |
| Concretizar | `spack -e hpc-ia concretize -f` |
| Listar specs | `spack -e hpc-ia find` |
| Instalar o que falta | `spack -e hpc-ia install` |
| Descobrir externos | `spack external find --all --not-buildable cmake cuda` |

---

## Prática de 5 minutos

```bash
spack --version
spack location -r
spack compiler list
spack info openblas | head -40
spack -e ./hpc-ia find

ls hpc-ia/.spack-env/view/include | head
ls hpc-ia/.spack-env/view/lib | head
```

&nbsp;

> Anote em um bloco de notas: versão do Spack, compilador, `install_tree` e as 4 specs do ambiente.
