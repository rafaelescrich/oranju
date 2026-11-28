#!/usr/bin/env bash
# Aplica /boot/authorized_keys no primeiro boot — sem senha na imagem.
# Se as chaves existirem, cria o usuário oranju (SSH key-only) e conclui o firstlogin.

set -euo pipefail

FLAG=/var/lib/oranju/boot-keys-applied
KEYS_BOOT=/boot/authorized_keys
KEYS_BOOT_ALT=/boot/oranju_authorized_keys
KEYS_OPI=/opi-config/authorized_keys
USER_NAME="${ORANJU_USER:-oranju}"
REAL_NAME="${ORANJU_REALNAME:-Oranju}"

mkdir -p /var/lib/oranju

if [[ -f "${FLAG}" ]]; then
	exit 0
fi

KEY_FILE=""
if [[ -f "${KEYS_BOOT}" && -s "${KEYS_BOOT}" ]]; then
	KEY_FILE="${KEYS_BOOT}"
elif [[ -f "${KEYS_BOOT_ALT}" && -s "${KEYS_BOOT_ALT}" ]]; then
	KEY_FILE="${KEYS_BOOT_ALT}"
elif [[ -f "${KEYS_OPI}" && -s "${KEYS_OPI}" ]]; then
	KEY_FILE="${KEYS_OPI}"
fi

if [[ -z "${KEY_FILE}" ]]; then
	echo "oranju-boot-keys: nenhuma chave em /boot/authorized_keys — firstlogin interativo permanece."
	touch "${FLAG}"
	exit 0
fi

echo "oranju-boot-keys: aplicando chaves de ${KEY_FILE}"

if ! id "${USER_NAME}" &>/dev/null; then
	adduser --quiet --disabled-password --gecos "${REAL_NAME}" "${USER_NAME}"
fi

# Grupos úteis (ignorar se não existirem)
for g in sudo netdev dialout video; do
	getent group "${g}" >/dev/null 2>&1 && usermod -aG "${g}" "${USER_NAME}" || true
done

install -d -m 0750 /etc/sudoers.d
cat >/etc/sudoers.d/90-oranju-firstboot-passwd <<EOF
${USER_NAME} ALL=(root) NOPASSWD: /usr/bin/passwd ${USER_NAME}
EOF
chmod 0440 /etc/sudoers.d/90-oranju-firstboot-passwd

install -d -m 0700 -o "${USER_NAME}" -g "${USER_NAME}" "/home/${USER_NAME}/.ssh"
install -m 0600 -o "${USER_NAME}" -g "${USER_NAME}" "${KEY_FILE}" \
	"/home/${USER_NAME}/.ssh/authorized_keys"

# Sem senha de login por padrão; só chave SSH até o usuário definir senha.
passwd -l "${USER_NAME}" >/dev/null 2>&1 || true
passwd -l root >/dev/null 2>&1 || true

# Root também recebe as chaves para recuperação inicial (opcional e explícito)
install -d -m 0700 /root/.ssh
install -m 0600 "${KEY_FILE}" /root/.ssh/authorized_keys

# SSH: preferir chave; senha desabilitada após provisionamento por chave
install -d /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/99-oranju-keys.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF

if systemctl is-active --quiet ssh || systemctl is-active --quiet sshd; then
	systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
fi

# Locale / timezone padrão Oranju (idempotente)
timedatectl set-timezone America/Sao_Paulo 2>/dev/null || true
if command -v localectl >/dev/null 2>&1; then
	localectl set-locale LANG=pt_BR.UTF-8 2>/dev/null || true
fi

hostnamectl set-hostname oranju 2>/dev/null || echo oranju >/etc/hostname

# Evita firstlogin interativo bloqueando headless
rm -f /root/.not_logged_in_yet

touch "${FLAG}"
echo "oranju-boot-keys: usuário ${USER_NAME} pronto (SSH key-only)."
