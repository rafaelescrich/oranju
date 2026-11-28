#!/usr/bin/env bash
# Assina checksums SHA256 de imagens candidatas / releases.
# Requer GPG key disponível (CI: secret GPG_PRIVATE_KEY).
set -euo pipefail

DIR="${1:-.}"
PATTERN="${2:-Oranju*.img*}"
KEY_ID="${ORANJU_GPG_KEY_ID:-}"

cd "${DIR}"

mapfile -t FILES < <(compgen -G "${PATTERN}" || true)
if [[ ${#FILES[@]} -eq 0 ]]; then
	# fallback: qualquer .img / .xz na pasta
	mapfile -t FILES < <(find . -maxdepth 1 -type f \( -name '*.img' -o -name '*.img.xz' -o -name '*.img.gz' \) | sed 's|^\./||' | sort)
fi

if [[ ${#FILES[@]} -eq 0 ]]; then
	echo "Nenhum artefato de imagem em ${DIR}" >&2
	exit 1
fi

SUMS="SHA256SUMS"
sha256sum "${FILES[@]}" | tee "${SUMS}"

if [[ -n "${KEY_ID}" ]]; then
	gpg --batch --yes --detach-sign --armor -u "${KEY_ID}" "${SUMS}"
	echo "Assinado: ${SUMS}.asc (key ${KEY_ID})"
elif gpg --list-secret-keys >/dev/null 2>&1; then
	gpg --batch --yes --detach-sign --armor "${SUMS}"
	echo "Assinado: ${SUMS}.asc (chave default)"
else
	echo "Aviso: GPG sem chave secreta — ${SUMS} gerado sem assinatura." >&2
	echo "Defina ORANJU_GPG_KEY_ID ou importe uma chave para assinar." >&2
fi

ls -lah "${SUMS}"* "${FILES[@]}" 2>/dev/null || true
