# Avaliação: rootfs em SSD USB (U-Boot no microSD)

Status: **avaliado, não padrão** na imagem Oranju 0.1.

## Ideia

- microSD: apenas SPL/U-Boot (+ talvez `/boot`)
- SSD USB: partição root ext4 — I/O bem mais rápido que cartão lento

## Por que não é o default ainda

1. Ordem de enumeração USB no H618/U-Boot pode variar entre hubs/cabos.
2. Precisa de `root=` estável (PARTUUID/UUID), não `/dev/sda1`.
3. Misturar com outras mudanças (desktop, edge) viola a regra de uma camada por vez.
4. Cold boot: SSD precisa estar alimentado e pronto quando o kernel monta root.

## Caminho recomendado (quando for ativar)

1. Validar a imagem Oranju padrão só no microSD.
2. Clonar rootfs para o SSD; ajustar `extlinux.conf` / `armbianEnv.txt` com `rootdev=UUID=...`.
3. Manter U-Boot no microSD (sem SPI nesta etapa).
4. Testar reboot, power-loss e hotplug (deve falhar de forma clara se o SSD sumir).

## Referências

- Device Tree: `sun50i-h618-orangepi-zero2w.dts`
- U-Boot: `orangepi_zero2w_defconfig`
- Armbian board: `config/boards/orangepizero2w.csc`
