#!/usr/bin/env bash
# Prepara o framework Armbian e aponta userpatches para este repositório.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARMBIAN_DIR="${ARMBIAN_DIR:-${ROOT}/.armbian/build}"
ARMBIAN_REPO="${ARMBIAN_REPO:-https://github.com/armbian/build.git}"
# Keep releases reproducible. This is the tested Armbian revision used by
# Oranju 0.2.x/0.3.0; override ARMBIAN_REF deliberately when updating it.
ARMBIAN_REF="${ARMBIAN_REF:-2f070312d4c5f9a025a8a5864629c66e7616b71a}"

mkdir -p "$(dirname "${ARMBIAN_DIR}")"

if [[ ! -d "${ARMBIAN_DIR}/.git" ]]; then
	echo "Clonando Armbian build → ${ARMBIAN_DIR}"
	git clone --filter=blob:none --no-checkout "${ARMBIAN_REPO}" "${ARMBIAN_DIR}"
fi

echo "Preparando Armbian ${ARMBIAN_REF} em ${ARMBIAN_DIR}"
if ! git -C "${ARMBIAN_DIR}" cat-file -e "${ARMBIAN_REF}^{commit}" 2>/dev/null; then
	git -C "${ARMBIAN_DIR}" fetch --depth=1 origin "${ARMBIAN_REF}"
fi
git -C "${ARMBIAN_DIR}" checkout --detach "${ARMBIAN_REF}"

# Ligar userpatches do Oranju (substitui o diretório padrão)
rm -rf "${ARMBIAN_DIR}/userpatches"
ln -sfn "${ROOT}/userpatches" "${ARMBIAN_DIR}/userpatches"

echo "Pronto: ${ARMBIAN_DIR}"
echo "Userpatches: ${ARMBIAN_DIR}/userpatches -> ${ROOT}/userpatches"
