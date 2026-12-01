# Notas específicas sobre Spack

Spack já está instalado no cluster; este projeto utiliza-o como gerenciador de
ambiente e dependências. Não instala Spack nem altera a instalação institucional.

## Pacotes do ambiente

- `openblas`: implementação BLAS usada pela versão CPU.
- `cuda`: toolkit/runtime e bibliotecas CUDA/cuBLAS usados pela versão GPU.
- `cmake`: configuração da compilação.
- `ninja`: backend de build opcional.

A disponibilidade dos pacotes e variantes deve ser verificada na instalação Spack local:

```bash
spack list openblas
spack list cuda
spack info openblas
spack info cuda
spack compiler list
spack external list
```

O manifesto é intencionalmente pouco restritivo. Após inventariar os nós, fixar versões
compatíveis e registrar o hash do ambiente concretizado (`spack.lock`). Se os nós tiverem
arquiteturas CPU distintas, não compartilhar binários compilados com `-march=native`
sem validar compatibilidade.

## NFS e install tree

O projeto não assume que `$spack/opt/spack` seja o caminho correto nem que um install
tree compartilhado via NFS seja a melhor opção. Confirmar:
- caminho do Spack e permissões;
- se o NFS exporta o mesmo caminho a todos os nós;
- compatibilidade de arquitetura e sistema operacional;
- política de cache e locks;
- se há instalações institucionais que devem ser reutilizadas.

Não alterar o install tree global. Preferir ambiente de projeto e caminho acordado com
a administração do cluster.
