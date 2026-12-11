<!-- .slide: class="center" -->

## Capítulo 2

# Acesso e inventário

*Antes de instalar, descubra o que já existe.*

---

## Conexão básica

```bash
# Forma direta
ssh usuario@hostname

# Com chave privada
ssh -i ~/.ssh/id_rsa usuario@hostname

# Porta customizada
ssh -i ~/.ssh/id_rsa -p 5522 usuario@hostname
```

&nbsp;

- A chave evita digitar senha a cada comando
- `chmod 600` na chave e `chmod 700` em `~/.ssh`
- Se a chave vier do PuTTY, converta para OpenSSH:

```bash
puttygen chave.ppk -O private-openssh -o ~/.ssh/id_rsa
```

---

## Configuração permanente

Arquivo `~/.ssh/config`:

```text
Host sagres
    HostName AAA.BBB.CCC.DDD
    Port NNNN
    User william.vianna
    IdentityFile ~/.ssh/privateKeySagres_openssh
    StrictHostKeyChecking accept-new
```

Depois basta:

```bash
ssh sagres
```

&nbsp;

> Um alias bem configurado reduz erro de digitação e deixa os tutoriais reproduzíveis.

---

## Primeiro contato com o Spack

```bash
hostname                         # confirme em qual nó você está
spack --version                  # 0.23.1
spack location -r                # /opt/software/spack
spack compiler list              # gcc@8.5.0 (único registrado)
cat ~/.spack/config.yaml         # install_tree do usuário
```

&nbsp;

- `spack location -r` é a raiz da instalação: use sempre ela, não um caminho "de memória"
- O compilador precisa estar registrado antes de qualquer concretização
- O `install_tree` do usuário é o único lugar onde você escreve

---

## Inventário do cluster

```bash
bash scripts/inspect-cluster.sh | tee reports/cluster-inventory.txt
```

O script é **somente leitura** e registra:

- nós, partições e estados (`sinfo`)
- CPUs, memória e `gres` de cada nó
- `nvidia-smi` com as duas A2
- Spack, compiladores e módulos institucionais
- presença dos pacotes do ambiente

&nbsp;

> Inventário é evidência: guarde o arquivo antes de compilar ou instalar.

---

## Confirme o casamento driver × toolkit

```bash
sinfo -N -o "%N %P %t %c %m %G"
srun --partition=gpu --gres=gpu:1 -n1 -c1 -t 5 \
  nvidia-smi --query-gpu=name,driver_version,compute_cap --format=csv
```

```text
PARTITION  NODELIST              STATE  CPUS MEMORY GRES
cpu        bartolomeu-dias       idle     64  ...
gpu        pedro-alvares-cabral  alloc     8  ...  gpu:2
```

- Driver 550.54.14 suporta **até CUDA 12.4**
- O toolkit 12.4.1 instalado atende esse limite
- O `/usr/local/cuda-12.9` do sistema **não** atende

&nbsp;

> `srun` em nó já alocado é o lugar certo para inspecionar GPU; o nó de login não tem GPU.

---

## Antes de seguir

- Confirme que você entra no cluster sem senha
- Rode `spack --version` e `spack location -r`
- Confirme o compilador com `spack compiler list`
- Verifique `~/.spack/config.yaml` e o `install_tree`
- Registre o inventário em `reports/`

&nbsp;

> No próximo capítulo: o vocabulário que o Spack usa para descrever tudo isso.
