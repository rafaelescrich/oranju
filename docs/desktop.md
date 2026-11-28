# Avaliação: GNOME completo vs apps individuais

Status: **não incluir desktop na imagem padrão**.

## Contexto Zero 2W

- 1–4 GB RAM; GNOME completo consome centenas de MB em idle.
- Oranju prioriza performance e administração remota (Cockpit + SSH).

## Decisão

| Opção | Veredito |
|-------|----------|
| GNOME completo | Não no default; só imagem experimental separada |
| Apps individuais | Preferível: instalar sob demanda via `apt` |
| Cockpit | Incluído — admin web sem DE |

## Se precisar de GUI

Instalar o mínimo necessário, não o metapacote desktop inteiro:

```bash
sudo apt update
sudo apt install --no-install-recommends firefox
# ou, se for o caso, um DE leve — validar RAM antes de gnome-shell
```

Imagem experimental futura (camada isolada):

```bash
./scripts/build.sh BUILD_DESKTOP=yes BUILD_MINIMAL=no DESKTOP_ENVIRONMENT=gnome
```

Só depois que headless + `current` + resolute estiverem estáveis.
