# Oranju — roadmap e decisões

Imagem Ubuntu LTS para Orange Pi Zero 2W (Armbian `current` + userspace padrão).

## Checklist

1. [x] Branding e wallpaper próprios (`branding/`, overlay MOTD/issue)
2. [x] Configuração inicial automática sem senha na imagem (`/boot/authorized_keys`, `docs/firstboot.md`)
3. [x] Cockpit para administração via navegador (`:9090`)
4. [x] Avaliar boot com rootfs em SSD USB mantendo U-Boot no microSD → `docs/usb-rootfs.md` (não default)
5. [x] CI para gerar imagens candidatas (`.github/workflows/build-image.yml`)
6. [x] Assinar checksums e publicar releases (`scripts/sign-release.sh`, `release.yml`)
7. [x] Avaliar Ubuntu 26.04 LTS → **adotado** (`resolute`; fallback `noble`)
8. [x] Avaliar GNOME completo vs apps individuais → **sem DE no default**; `docs/desktop.md`

## Regra de regressão

Não adicionar simultaneamente desktop, kernel experimental, boot pelo SPI e rootfs USB. Alterar uma camada por vez torna possível descobrir a origem de uma regressão.

## Camada padrão atual

- `BOARD=orangepizero2w`
- `BRANCH=current`
- `RELEASE=resolute`
- `BUILD_DESKTOP=no` / `BUILD_MINIMAL=yes`
- Governor `ondemand` (workaround para panic do `sugov` no kernel 6.18.39), journal limitado, zram Armbian

## 18. Referências técnicas

- [Armbian para Orange Pi Zero 2W](https://armbian.com/boards/orangepizero2w)
- [Framework de build do Armbian](https://github.com/armbian/build)
- [Preparação do build](https://docs.armbian.com/Developer-Guide_Build-Preparation/)
- [Configurações fornecidas pelo usuário](https://docs.armbian.com/Developer-Guide_User-Configurations/)
- [Firstboot / autoconfig](https://docs.armbian.com/User-Guide_Autoconfig/)
- [Configuração da placa Zero 2W no Armbian](https://github.com/armbian/build/blob/main/config/boards/orangepizero2w.csc)
- [Patches DRM para H616/H618](https://github.com/armbian/build/tree/main/patch/kernel/archive/sunxi-6.18/patches.drm)
- [Patches AC200, Ethernet e áudio](https://github.com/armbian/build/tree/main/patch/kernel/archive/sunxi-6.18/patches.armbian)
- [Device Tree mainline do Zero 2W](https://github.com/torvalds/linux/blob/master/arch/arm64/boot/dts/allwinner/sun50i-h618-orangepi-zero2w.dts)
- [U-Boot defconfig do Zero 2W](https://github.com/u-boot/u-boot/blob/master/configs/orangepi_zero2w_defconfig)
