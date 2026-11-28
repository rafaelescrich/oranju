#!/usr/bin/env bash
# Gera a imagem Oranju (Orange Pi Zero 2W) via Armbian.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=/dev/null
source "${ROOT}/scripts/prepare-armbian.sh"

ARMBIAN_DIR="${ARMBIAN_DIR:-${ROOT}/.armbian/build}"
cd "${ARMBIAN_DIR}"

# Armbian's global `sync` can block forever on unrelated WSL mounts. All build
# inputs and outputs live on the current build filesystem, so use syncfs for
# that filesystem when the build host is WSL.
if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
	python3 - "${ARMBIAN_DIR}/lib/functions/host/host-utils.sh" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
new = 'bash -c "timeout --signal=9 ${timeout_seconds} sync -f . &> /dev/null" &> /dev/null'
old_variants = (
    'bash -c "timeout --signal=9 ${timeout_seconds} sync &> /dev/null" &> /dev/null',
    'bash -c "timeout --signal=9 ${timeout_seconds} sync -f /armbian/config &> /dev/null" &> /dev/null',
)
if new not in text:
    for old in old_variants:
        if old in text:
            path.write_text(text.replace(old, new, 1))
            break
    else:
        raise SystemExit(f"could not locate Armbian sync command in {path}")
if new not in path.read_text():
    raise SystemExit(f"could not locate Armbian sync command in {path}")
PY
	python3 - "${ARMBIAN_DIR}/lib/functions/image/partitioning.sh" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
old = "run_host_command_logged sfdisk "
new = "run_host_command_logged /armbian/userpatches/sfdisk-wsl "
if old in text:
    path.write_text(text.replace(old, new))
elif new not in text:
    raise SystemExit(f"could not locate Armbian sfdisk command in {path}")
PY
fi

# Docker é o caminho padrão/reproduzível do Armbian
export DOCKER_ARMBIAN_FLAGS="${DOCKER_ARMBIAN_FLAGS:---privileged}"
# Em WSL2, o Armbian aborta se não detectar Windows Terminal via WT_SESSION.
# O locale já é forçado para UTF-8 aqui; não deixe a heurística bloquear builds.
export LANG="${LANG:-C.UTF-8}"
export LC_ALL="${LC_ALL:-C.UTF-8}"
export PESTER_TERMINAL="${PESTER_TERMINAL:-no}"
export NAMESERVER="${NAMESERVER:-1.1.1.1}"
export DOCKER_SKIP_UPDATE="${DOCKER_SKIP_UPDATE:-yes}"

ARGS=(
	oranju
	ENABLE_EXTENSIONS=oranju-docker-dns,oranju-opi-config
	OPI_CONFIG_SIZE_MIB=128
	NETWORKING_STACK=network-manager
	BOARD=orangepizero2w
	BRANCH=current
	KERNELBRANCH=tag:v6.18.39
	RELEASE=resolute
	BUILD_DESKTOP=no
	BUILD_MINIMAL=yes
	KERNEL_CONFIGURE=no
	COMPRESS_OUTPUTIMAGE=sha,img
	NAMESERVER="${NAMESERVER}"
)

# Permite override: ./scripts/build.sh RELEASE=noble BRANCH=current
EXTRA=("$@")

echo "Building Oranju: ${ARGS[*]} ${EXTRA[*]:-}"
./compile.sh "${ARGS[@]}" "${EXTRA[@]}"

OUTPUT_DIR="${ARMBIAN_DIR}/output/images"
echo "Imagens em: ${OUTPUT_DIR}"
ls -lah "${OUTPUT_DIR}" 2>/dev/null || true
