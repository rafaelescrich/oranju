#!/usr/bin/env bash
# arguments: $RELEASE $LINUXFAMILY $BOARD $BUILD_DESKTOP
#
# Customização Oranju — executada em chroot antes de finalizar a imagem.
# Preferir pacotes Ubuntu do archive; evitar hacks que quebrem apt upgrade.

set -euo pipefail

RELEASE="${1:-}"
LINUXFAMILY="${2:-}"
BOARD="${3:-}"
BUILD_DESKTOP="${4:-}"

OVERLAY="/tmp/overlay"

echo "Oranju customize-image: release=${RELEASE} board=${BOARD} desktop=${BUILD_DESKTOP}"

export DEBIAN_FRONTEND=noninteractive

# --- Branding / wallpaper ---
install -d /usr/share/oranju/wallpapers
install -d /usr/share/oranju/branding
install -d /etc/oranju

if [[ -d "${OVERLAY}/usr/share/oranju" ]]; then
	cp -a "${OVERLAY}/usr/share/oranju/." /usr/share/oranju/
fi

if [[ -f "${OVERLAY}/etc/oranju/issue" ]]; then
	install -m 0644 "${OVERLAY}/etc/oranju/issue" /etc/oranju/issue
	# issue.net para SSH banner leve
	install -m 0644 "${OVERLAY}/etc/oranju/issue" /etc/issue.net
fi

if [[ -f "${OVERLAY}/etc/update-motd.d/05-oranju" ]]; then
	install -m 0755 "${OVERLAY}/etc/update-motd.d/05-oranju" /etc/update-motd.d/05-oranju
fi

# --- Firstboot helpers (sem senha na imagem) ---
install -d /usr/lib/oranju
if [[ -f "${OVERLAY}/usr/lib/oranju/apply-boot-keys.sh" ]]; then
	install -m 0755 "${OVERLAY}/usr/lib/oranju/apply-boot-keys.sh" /usr/lib/oranju/apply-boot-keys.sh
fi
if [[ -f "${OVERLAY}/etc/systemd/system/oranju-boot-keys.service" ]]; then
	install -m 0644 "${OVERLAY}/etc/systemd/system/oranju-boot-keys.service" \
		/etc/systemd/system/oranju-boot-keys.service
	systemctl enable oranju-boot-keys.service
fi

# --- USB-C recovery link (ECM Ethernet + ACM serial console) ---
if [[ -f "${OVERLAY}/usr/lib/oranju/setup-usb-gadget.sh" ]]; then
	install -m 0755 "${OVERLAY}/usr/lib/oranju/setup-usb-gadget.sh" \
		/usr/lib/oranju/setup-usb-gadget.sh
fi
if [[ -f "${OVERLAY}/etc/systemd/system/oranju-usb-gadget.service" ]]; then
	install -m 0644 "${OVERLAY}/etc/systemd/system/oranju-usb-gadget.service" \
		/etc/systemd/system/oranju-usb-gadget.service
	systemctl enable oranju-usb-gadget.service
	systemctl enable serial-getty@ttyGS0.service
fi
if [[ -f "${OVERLAY}/etc/NetworkManager/system-connections/oranju-usb.nmconnection" ]]; then
	install -d -m 0700 /etc/NetworkManager/system-connections
	install -m 0600 "${OVERLAY}/etc/NetworkManager/system-connections/oranju-usb.nmconnection" \
		/etc/NetworkManager/system-connections/oranju-usb.nmconnection
fi
if [[ -f "${OVERLAY}/etc/udev/rules.d/90-oranju-usb-gadget.rules" ]]; then
	install -d -m 0755 /etc/udev/rules.d
	install -m 0644 "${OVERLAY}/etc/udev/rules.d/90-oranju-usb-gadget.rules" \
		/etc/udev/rules.d/90-oranju-usb-gadget.rules
fi
if [[ -f "${OVERLAY}/usr/lib/oranju/activate-usb-network.sh" ]]; then
	install -m 0755 "${OVERLAY}/usr/lib/oranju/activate-usb-network.sh" \
		/usr/lib/oranju/activate-usb-network.sh
fi
if [[ -f "${OVERLAY}/etc/systemd/system/oranju-usb-network.service" ]]; then
	install -m 0644 "${OVERLAY}/etc/systemd/system/oranju-usb-network.service" \
		/etc/systemd/system/oranju-usb-network.service
	systemctl enable oranju-usb-network.service
fi

# Exemplos no boot (FAT) — o usuário copia authorized_keys / user-data
install -d /boot
if [[ -d "${OVERLAY}/boot" ]]; then
	cp -a "${OVERLAY}/boot/." /boot/
fi

# --- Base tools (no Cockpit on Zero2W by default: too heavy, caused hung_task panics) ---
apt-get update
apt-get install -y --no-install-recommends \
	curl \
	ca-certificates

# Cockpit optional: set ORANJU_ENABLE_COCKPIT=yes to bake it in.
if [[ "${ORANJU_ENABLE_COCKPIT:-no}" == "yes" ]]; then
	apt-get install -y --no-install-recommends \
		cockpit cockpit-networkmanager cockpit-packagekit cockpit-storaged
	systemctl enable cockpit.socket || true
else
	systemctl disable cockpit.socket 2>/dev/null || true
	systemctl mask cockpit.socket cockpit.service 2>/dev/null || true
fi

# SSH: sem autenticação por senha na rede. Console local ainda usa firstlogin.
install -d /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/99-oranju-security.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF

# --- Performance / SD wear (defaults Ubuntu + ajustes leves) ---
# zram já vem do Armbian; limitar journal no cartão.
install -d /etc/systemd/journald.conf.d
cat >/etc/systemd/journald.conf.d/oranju.conf <<'EOF'
[Journal]
SystemMaxUse=64M
RuntimeMaxUse=32M
EOF

# Linux 6.18.39 on the H618 can corrupt the deadline runqueue from the
# schedutil worker (sugov:0), panicking in rb_erase/dequeue_task_dl during
# boot. Keep frequency scaling dynamic with ondemand, which is also the
# kernel package's compiled-in default.
if [[ -f /etc/default/cpufrequtils ]]; then
	sed -i 's/^ENABLE=.*/ENABLE=true/' /etc/default/cpufrequtils || true
	sed -i 's/^GOVERNOR=.*/GOVERNOR="ondemand"/' /etc/default/cpufrequtils || true
fi

# Apply the safe governor before network and USB gadget services add load.
cat >/etc/systemd/system/oranju-cpufreq-safe.service <<'EOF'
[Unit]
Description=Use stable CPU frequency governor on Orange Pi Zero 2W
DefaultDependencies=no
After=systemd-modules-load.service
Before=oranju-usb-gadget.service NetworkManager.service

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'for policy in /sys/devices/system/cpu/cpufreq/policy*; do [ -w "$policy/scaling_governor" ] && printf ondemand >"$policy/scaling_governor"; done'
RemainAfterExit=yes

[Install]
WantedBy=sysinit.target
EOF
systemctl enable oranju-cpufreq-safe.service

# Hostname padrão; firstboot / cloud-init podem sobrescrever
echo "oranju" >/etc/hostname

# OrangeForge owns unattended provisioning. Armbian's interactive first-login
# hook otherwise starts on the auto-login console at the same time, races on
# /etc/netplan/*.tmp, and can exit before OrangeForge brings Wi-Fi up.
rm -f /root/.not_logged_in_yet
rm -f /etc/systemd/system/getty@.service.d/override.conf
rm -f /etc/systemd/system/getty@tty1.service.d/override.conf

# Remover artefatos de build

# --- OrangeForge first-boot agent ---
install -d /usr/libexec
install -d /opi-config/logs /opi-config/status
if [[ -f "${OVERLAY}/usr/libexec/orangeforge-firstboot" ]]; then
	install -m 0755 "${OVERLAY}/usr/libexec/orangeforge-firstboot" /usr/libexec/orangeforge-firstboot
fi
if [[ -f "${OVERLAY}/etc/systemd/system/orangeforge-firstboot.service" ]]; then
	install -m 0644 "${OVERLAY}/etc/systemd/system/orangeforge-firstboot.service" \
		/etc/systemd/system/orangeforge-firstboot.service
	systemctl enable orangeforge-firstboot.service
fi

# Ensure NetworkManager tools for first-boot Wi-Fi profiles
apt-get install -y --no-install-recommends \
	dnsmasq-base \
	network-manager \
	openssh-server \
	avahi-daemon \
	wpasupplicant || true
systemctl enable NetworkManager.service || true
systemctl enable ssh.service || true
systemctl enable avahi-daemon.service || true


# --- Zero2W stability ---
# Prefer NetworkManager; avoid broken netplan tmp renames racing NM.
mkdir -p /etc/netplan
cat >/etc/netplan/00-oranju-renderer.yaml <<'NP'
network:
  version: 2
  renderer: NetworkManager
NP

# Do not panic the whole board on hung tasks (log only).
mkdir -p /etc/sysctl.d
cat >/etc/sysctl.d/99-oranju-stability.conf <<'SYS'
kernel.hung_task_timeout_secs = 240
kernel.hung_task_panic = 0
SYS

# Soften boot pressure: wait-online should not block forever.
mkdir -p /etc/systemd/system/NetworkManager-wait-online.service.d
cat >/etc/systemd/system/NetworkManager-wait-online.service.d/oranju.conf <<'WO'
[Service]
TimeoutStartSec=30
WO

# ssh after NM, but not gated on firstboot (firstboot can take a while on Wi-Fi).
mkdir -p /etc/systemd/system/ssh.service.d
cat >/etc/systemd/system/ssh.service.d/oranju-delay.conf <<'SSH'
[Unit]
After=NetworkManager.service
SSH


apt-get clean
rm -rf /var/lib/apt/lists/*

echo "Oranju customize-image: done"
