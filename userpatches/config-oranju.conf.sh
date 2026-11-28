# Oranju — Orange Pi Zero 2W image
# Ubuntu userspace padrão + kernel Armbian current (uma camada estável por vez).
#
# Uso:
#   ./scripts/build.sh
#   # ou, dentro do clone do Armbian:
#   ./compile.sh oranju

# --- Hardware / boot ---
BOARD="orangepizero2w"
BRANCH="current"          # estável; não usar edge junto com outras mudanças
KERNELBRANCH="tag:v6.18.39" # versão testada com o patchset Armbian fixado
RELEASE="resolute"        # Ubuntu 26.04 LTS
EXPERT="yes"

# --- Imagem: headless, leve, performática ---
BUILD_DESKTOP="no"
BUILD_MINIMAL="yes"
INSTALL_HEADERS="no"
KERNEL_CONFIGURE="no"
COMPRESS_OUTPUTIMAGE="sha,img"
# Mantém o base-files original do Ubuntu. No resolute, o base-files
# reversionado do Armbian conflita com libc6 (Breaks: base-files < 13.3~).
KEEP_ORIGINAL_OS_RELEASE="yes"

# --- Branding ---
VENDOR="Oranju"
VENDORPRETTYNAME="Oranju"
VENDORCOLOR="232;93;26"   # laranja
VENDORURL="https://github.com/oranju/oranju"
VENDORDOCS="https://github.com/oranju/oranju/blob/main/README.md"
VENDORSUPPORT="https://github.com/oranju/oranju/issues"
VENDORBUGS="https://github.com/oranju/oranju/issues"
VENDORPRIVACY="https://github.com/oranju/oranju"
MAINTAINER="Oranju"
MAINTAINERMAIL="oranju@localhost"

# Sem PRESET de senha. Headless: /boot/authorized_keys (docs/firstboot.md).
# SSH por senha desligado em customize-image.sh.

# --- OrangeForge OPI_CONFIG FAT partition (see extensions/oranju-opi-config.sh) ---
ENABLE_EXTENSIONS="oranju-docker-dns,oranju-opi-config"
OPI_CONFIG_SIZE_MIB=128
NETWORKING_STACK=network-manager
