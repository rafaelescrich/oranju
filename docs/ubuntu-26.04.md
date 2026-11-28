# Avaliação: Ubuntu 26.04 LTS (resolute)

Status: **adotado como padrão** do Oranju.

| Release | Codinome | Papel |
|---------|----------|--------|
| 26.04 LTS | resolute | Default — LTS atual, suportado no Armbian |
| 24.04 LTS | noble | Fallback: `./scripts/build.sh RELEASE=noble` |

## Por quê resolute

- Userspace Ubuntu LTS alinhado a `apt` upstream (menos surpresas em upgrade).
- Armbian marca `resolute` como supported (ciclo 26.x).
- Kernel permanece `current` (BSP), independente do userspace.

## Rollback

Se um pacote Ubuntu 26.04 regredir no Zero 2W:

```bash
./scripts/build.sh RELEASE=noble BRANCH=current
```

Não misturar mudança de RELEASE com `BRANCH=edge` no mesmo experimento.
