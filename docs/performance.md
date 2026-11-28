# Performance — Orange Pi Zero 2W (H618)

Objetivo: máximo desempenho **sustentável** com userspace Ubuntu padrão.

## Camada atual (padrão Oranju)

| Camada | Escolha | Motivo |
|--------|---------|--------|
| Userspace | Ubuntu 26.04 LTS (`resolute`) | LTS, `apt upgrade` previsível |
| Kernel | Armbian `current` | Estável + patches H616/H618 necessários |
| Desktop | Nenhum | RAM livre (1–2 GB típicos) |
| I/O | rootfs no microSD | Simples; SSD USB é etapa seguinte |
| CPU governor | `ondemand` | Scaling dinâmico sem o crash do worker `sugov` observado no kernel 6.18.39 |

## O que maximiza performance de verdade

1. **Não instalar GNOME completo** no Zero 2W com pouca RAM — use Cockpit + SSH.
2. **Kernel `current`**, não `edge`, até validar uma mudança por vez.
3. **SSD USB para rootfs** (ver `docs/usb-rootfs.md`) — maior ganho de I/O vs microSD lento.
4. **Cooling** — o H618 limita frequência sob temperatura; governor `performance` pode piorar throughput médio.
5. Manter `zram` (padrão Armbian) e journal limitado (já na imagem).

O `schedutil` não deve ser usado nesta versão: no H618 com o kernel 6.18.39,
o worker `sugov` pode causar um oops em `rb_erase`/`dequeue_task_dl` durante o
boot. A imagem aplica `ondemand` antes dos serviços de rede e USB.

## Opcional: governor performance

Só se houver dissipação adequada:

```bash
sudo sed -i 's/^GOVERNOR=.*/GOVERNOR="performance"/' /etc/default/cpufrequtils
sudo systemctl restart cpufrequtils
```

## O que não fazer ao mesmo tempo

Não combinar numa única imagem experimental: desktop + kernel `edge` + boot SPI + rootfs USB. Regressões ficam impossíveis de isolar (ver blueprint).
