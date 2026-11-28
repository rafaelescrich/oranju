# Oranju

Imagem **Ubuntu LTS** para [Orange Pi Zero 2W](https://armbian.com/boards/orangepizero2w), com o mínimo de customização fora do archive Ubuntu — para `apt upgrade` continuar previsível — e foco em performance sustentável no H618.

## O que vem na imagem

| Item | Escolha |
|------|---------|
| Userspace | Ubuntu 26.04 LTS (`resolute`) |
| Kernel / U-Boot | Armbian `current` (necessário para H618) |
| Perfil | Headless minimal + **Cockpit** (`:9090`) |
| Senha na imagem | **Não** — use `/boot/authorized_keys` ou `OPI_CONFIG` |
| Provisioning | FAT `OPI_CONFIG` + `orangeforge-firstboot` |
| USB-C recovery | ECM Ethernet (`192.168.7.2`) + ACM serial console |
| Desktop | Não (avaliado em [docs/desktop.md](docs/desktop.md)) |
| Rootfs USB | Não no default ([docs/usb-rootfs.md](docs/usb-rootfs.md)) |

## Boot rápido

```bash
# 1) Build (Docker + Armbian)
./scripts/build.sh

# 2) Grave o .img no microSD, monte a partição boot e copie sua chave:
cp ~/.ssh/id_ed25519.pub /mnt/boot/authorized_keys

# 3) Primeiro acesso por SSH via USB-C
ssh oranju@192.168.7.2

# 4) Opcional: habilite login no Cockpit e acesse https://<ip>:9090
sudo passwd oranju
sudo rm /etc/sudoers.d/90-oranju-firstboot-passwd
```

Detalhes: [docs/firstboot.md](docs/firstboot.md) · [USB-C](docs/usb-gadget.md) · performance: [docs/performance.md](docs/performance.md)

## Build

Requisitos: Linux x86_64, Docker, ~30 GB livres.

Em WSL2, o wrapper define `PESTER_TERMINAL=no`, `C.UTF-8`, `NAMESERVER=1.1.1.1` e `DOCKER_SKIP_UPDATE=yes` para evitar falsos bloqueios de terminal, DNS quebrado dentro do Docker e rebuild desnecessário da imagem base.
O framework Armbian fica fixado numa revisão testada; use `ARMBIAN_REF=<commit>`
somente para testar uma atualização deliberada.
O kernel também fica fixado em `v6.18.39`, evitando que uma nova versão estável
quebre silenciosamente o patchset da placa.

```bash
./scripts/build.sh
# fallback LTS anterior:
./scripts/build.sh RELEASE=noble
```

Artefatos em `.armbian/build/output/images/`.

Gravar no microSD:

```bash
lsblk
sudo dd if=.armbian/build/output/images/<imagem>.img of=/dev/<sdX> bs=4M status=progress conv=fsync
sync
```

Depois remova e reinsira o microSD para montar a partição boot e copiar `authorized_keys`.

Assinar checksums:

```bash
./scripts/sign-release.sh .armbian/build/output/images
```

## CI / releases

- `build-image.yml` — candidatos em cada push relevante  
- `release.yml` — tag `v*` gera release GitHub + `SHA256SUMS` / `.asc`  
  Secrets: `ORANJU_GPG_PRIVATE_KEY`, `ORANJU_GPG_KEY_ID`, opcional `ORANJU_GPG_PASSPHRASE`

## Princípio de regressão

Não misturar numa tacada: desktop + kernel `edge` + boot SPI + rootfs USB. Uma camada por vez.

## Layout

```
userpatches/          # config Armbian (oranju)
  customize-image.sh
  firstboot.conf
  overlay/            # arquivos injetados na imagem
scripts/              # prepare, build, sign
branding/             # logo + wallpaper
docs/                 # firstboot, performance, avaliações
```

## Referências

Ver [blueprint.md](blueprint.md).
