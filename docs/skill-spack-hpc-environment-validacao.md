# Validação da skill `spack-hpc-environment`

> Data: **2026-12-11** · Nó: `mgt1` · SO: Rocky Linux 8.9 · Spack: **0.23.1**
> Local da skill: `.agents/skills/spack-hpc-environment/`
> Este documento registra **apenas o que foi executado**. Nenhum pacote foi instalado
> e nenhum job Slurm foi submetido durante a validação.

## 1. Escopo da validação

Verificar estrutura, consistência documental, segurança dos scripts e o
comportamento dos scripts de diagnóstico/validação sobre o ambiente real do projeto
(`hpc-ia/`). Testes que exigem hardware dedicado ou instalação ficaram como
`PENDENTE`.

## 2. Resumo

| Status | Quantidade |
|---|---|
| APROVADO | 12 (3 deles por inspeção de artefato) |
| REPROVADO | 0 |
| NÃO EXECUTADO | 4 |
| PENDENTE | 2 |

## 3. Testes executados

### 3.0 Rastreabilidade dos critérios de aceitação

| Critério | Descrição | Teste |
|---|---|---|
| CA-001 | Estrutura e frontmatter da skill conformes | T-01 |
| CA-002 | Todo caminho citado existe | T-02 |
| CA-003 | Scripts sintaticamente válidos e somente leitura | T-03, T-09 |
| CA-004 | Diagnóstico funciona sobre o cluster real | T-04, T-05 |
| CA-005 | Validação distingue aprovado de pendente | T-06 |
| CA-006 | Evidências consolidadas a partir dos artefatos | T-07, T-11 |
| CA-007 | Manifesto template aceito pelo Spack 0.23.1 | T-08 |
| CA-008 | Gates A1–A5 definidos | T-10 |
| CA-009 | Política de Git preserva manifesto e lock | T-12 |

### T-01 — Estrutura de arquivos — APROVADO

Comando: `find .agents/skills/spack-hpc-environment -type f`.

Resultado: 25 arquivos — `SKILL.md`, 10 referências, 8 templates (incluindo
`.gitignore`), 4 scripts, 2 perfis. Frontmatter válido: `name:
spack-hpc-environment` (igual ao nome da pasta), `description` e `argument-hint`
presentes entre marcadores `---`.

### T-02 — Consistência de caminhos — APROVADO

Comando: extração de todos os caminhos `` `./...` `` do `SKILL.md` e teste de
existência.

Resultado: 24 caminhos, **24 OK, 0 ausentes**. Revisão adicional corrigiu 5
referências internas que apontavam `./templates/...` ou `references/...` a partir do
diretório `references/` (passaram a usar `../templates/...` e `./<arquivo>.md`).

### T-03 — Sintaxe dos scripts — APROVADO

Comando: `bash -n` nos quatro scripts.

Resultado: 4/4 sem erro de sintaxe. `shellcheck` **não está instalado** no nó; análise
estática dedicada não foi executada (ver §5).

### T-04 — `inspect-hpc.sh` (somente leitura) — APROVADO

Comando: `bash scripts/inspect-hpc.sh --out /tmp/inv-hpc.txt`.

Resultado: exit `0`, 111 linhas, seções de SO, CPU, memória, disco, GPU, Slurm, NFS.
Confirmou `mgt1`, Rocky Linux 8.9 e ausência de `nvidia-smi` no nó de login (comportamento
esperado, registrado como indisponível).

### T-05 — `inspect-spack.sh` (somente leitura) — APROVADO

Comando: `bash scripts/inspect-spack.sh --env ./hpc-ia --out /tmp/inv-spack.txt`.

Resultado: exit `0`, 271 linhas. Identificou Spack 0.23.1, raiz `/opt/software/spack`,
`install_tree` do usuário, compiladores, ambiente e, a partir do lock,
`lock_version=5`, `concrete_specs=36` e externos `glibc@2.28 -> /usr` e
`cuda@12.4.1 -> /opt/software/spack/.../cuda-12.4.1-keiif6ssnp6ie2fldnbjbhuh2j55isb7`.
Nenhum comando de concretização/instalação foi chamado.

### T-06 — `validate-environment.sh` — APROVADO (com pendência de GPU)

Comando: `bash scripts/validate-environment.sh ./hpc-ia --log /tmp/validate.log`.

Resultado: `aprovado=12 reprovado=0 pendente=1 nao_executado=2`, exit `4`.
Destaques: `sgemm` compilou/linkou contra `openblas` da view com
`max_abs_error=0.000e+00`; OpenMP reportou `threads=64`; `cmake 3.27.9` e
`ninja 1.11.1` presentes; `nvcc` 12.4 encontrado.

O teste CUDA ficou **PENDENTE** porque não havia alocação Slurm (`SLURM_JOB_ID`
ausente): o script recusou-se a executar CUDA no nó de login. Isso é evidência
comportamental do Gate A4 (não declarar sucesso sem recurso alocado).

### T-07 — `generate-report.sh` — APROVADO

Comando: `bash scripts/generate-report.sh --reports ./reports --out /tmp/consolidado.md`.

Resultado: exit `0`; consolidou 8 jobs (`cpu`, `gpu-node-cpu`, `gpu1`, `gpu2`) em
tabela Markdown, preenchendo `N`/`REPS` a partir do CSV quando ausentes no metadado.

Alertas reais detectados (não corrigidos nesta tarefa, por estarem fora de escopo):

- metadados não registram `N` e `REPS` (exigência do `AGENTS.md`);
- jobs de GPU registram `gres=none` (uso de `SLURM_JOB_GRES` em vez de `scontrol`);
- `CUDA_VISIBLE_DEVICES` vazio no metadado de jobs de GPU.

### T-08 — Template `spack.yaml` — APROVADO

Comando 1: parse YAML via `spack python` (PyYAML do próprio Spack).
Resultado: chaves `concretizer`, `packages`, `specs`, `view`; 3 specs; `cuda`
com `buildable: false`; `view: true`; `unify: true`.

Comando 2: cópia preenchida em `/tmp/envtest` e
`spack -e /tmp/envtest config get packages`.
Resultado: manifesto aceito pelo leitor de configuração do Spack 0.23.1, com o
externo CUDA declarado. Nenhuma concretização foi executada.

### T-09 — Auditoria de segurança dos scripts — APROVADO

Comando: busca por execução de `spack install|concretize|spec`, `sbatch`, `srun`,
`sudo` nos scripts.

Resultado: nenhuma ocorrência executável. Os scripts são somente leitura; mensagens
que citam `spack install` são texto explicativo, não comando.

### T-10 — Gates de aprovação — APROVADO (inspeção)

Verificação: `A1`–`A5` aparecem no `SKILL.md` e em
`references/security-and-approval.md`. O `SKILL.md` instrui pedir aprovação antes de
gravar manifesto/concretizar (A2), instalar (A3) e submeter job (A4), e define A5 para
mudança de escopo. Comportamento bloqueante observado em T-06 (GPU não testada sem
alocação).

### T-11 — Handoff e retomada — APROVADO (inspeção + artefato real)

`templates/HANDOFF.md` contém as 22 seções exigidas; o protocolo define os cinco
status (`CONCLUÍDO`, `EXECUTADO_NÃO_VALIDADO`, `PLANEJADO`, `BLOQUEADO`, `PENDENTE`)
e a regra de reconfirmar estado dinâmico.

Evidência de retomada sem conversa anterior: o estado do ambiente pôde ser
reconstruído apenas por artefatos — `spack -e ./hpc-ia find` (lock) e
`generate-report.sh` sobre `reports/`.

### T-12 — Política de versionamento — APROVADO

Verificação: `templates/.gitignore` **não** ignora `spack.yaml`/`spack.lock`;
ignora `.spack-env/`, `build/`, saídas de job (`*.out`, `*.err`), temporários,
segredos e artefatos LaTeX intermediários, preservando `reports/final/`.

## 4. Não executado / pendente

### 4.1 Não executado (4)

| ID | Teste | Motivo |
|---|---|---|
| — | Instalação real de pacote via `spack install` | exigiria Gate A3 e alteraria a árvore do usuário; fora do escopo de criação da skill |
| — | Submissão real de job Slurm | exigiria Gate A4 e consumiria recurso compartilhado |
| — | Teste MPI com 2 ranks (`--mpi`) | execução de `mpirun` no nó de login pode contrariar política local; requer nó alocado |
| — | Simulação de dois agentes em sessões distintas | requer sessão separada; substituído por teste de reconstrução via artefatos (T-11) |

### 4.2 Pendente (2)

| ID | Teste | Bloqueio | Como desbloquear |
|---|---|---|---|
| — | Teste CUDA em dispositivo | sem alocação Slurm | `srun --gres=gpu:1 ... validate-environment.sh` |
| — | `shellcheck` | não instalado no nó | instalar no ambiente do usuário e reexecutar |

## 5. Limitações

1. **Documentação oficial online não foi consultada** nesta sessão. Os comandos
   documentados foram verificados diretamente contra a instalação local (Spack
   0.23.1), inclusive flags de `install`, `concretize`, `buildcache`, `env`, `gc` e
   `find --format`. Em outra versão, a skill orienta reconfirmar com `--help`.
2. Nenhuma validação com GPU ocorreu; o caminho CUDA permanece `PENDENTE` até existir
   alocação.
3. A skill foi testada no cluster Escola de Sagres; o perfil genérico é
   necessariamente não verificado.
4. `shellcheck` ausente limita a análise estática dos scripts.
5. Os alertas de integridade de metadados (T-07) foram **detectados**, não corrigidos:
   alteram `scripts/slurm-common.sh` do projeto, fora do escopo desta tarefa.
6. O linter de Markdown do editor reporta `MD060` (estilo de separador de tabela) e
   `MD033` (placeholders `<...>` em templates). São avisos de estilo; foram mantidos
   para preservar a convenção compacta já usada em `README.md` e `HANDOFF.md`.

## 6. Próximos passos recomendados

1. Executar `validate-environment.sh` dentro de alocação com 1 GPU para concluir os
   itens `PENDENTE` de CUDA.
2. Testar o fluxo completo de aprovação em uma sessão real, registrando A1–A4 em
   `INSTALLATION-LOG.md`.
3. Corrigir a captura de metadados do projeto (`N`, `REPS`, GRES via
   `scontrol show job`, `CUDA_VISIBLE_DEVICES` no passo `srun`) — mudança de escopo
   separada, com Gate A5.
4. Instalar `shellcheck` no ambiente do usuário e reexecutar a análise.
