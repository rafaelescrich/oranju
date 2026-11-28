#!/bin/sh
# Expose the Zero 2W USB-C peripheral port as Ethernet and a serial console.

set -eu

GADGET=/sys/kernel/config/usb_gadget/oranju
CONFIG="$GADGET/configs/c.1"
LOG=/opi-config/logs/usb-gadget.log

log() {
	line="$(date -u +%Y-%m-%dT%H:%M:%SZ) $*"
	echo "$line"
	if [ -d /opi-config ] && mountpoint -q /opi-config; then
		mkdir -p /opi-config/logs
		printf '%s\n' "$line" >>"$LOG"
	fi
}

fail() {
	status=$?
	log "failed status=$status udcs=$(find /sys/class/udc -mindepth 1 -maxdepth 1 -printf '%f ' 2>/dev/null || true) bound=$(cat "$GADGET/UDC" 2>/dev/null || true)"
	exit "$status"
}
trap fail HUP INT TERM EXIT

log 'starting USB gadget setup'

modprobe libcomposite
modprobe usb_f_ecm
modprobe usb_f_acm
# The H618 OTG controller is modular. Load it explicitly so the UDC exists
# before this early-boot service attempts to bind the composite gadget.
modprobe musb_hdrc
modprobe sunxi

if ! mountpoint -q /sys/kernel/config; then
	mount -t configfs configfs /sys/kernel/config
fi

mkdir -p "$GADGET"

# Linux Foundation multifunction gadget IDs. The device-class tuple tells
# macOS that the CDC functions belong to one composite device.
printf '0x1d6b' >"$GADGET/idVendor"
printf '0x0104' >"$GADGET/idProduct"
printf '0x0200' >"$GADGET/bcdUSB"
printf '0x0100' >"$GADGET/bcdDevice"
printf '0xEF' >"$GADGET/bDeviceClass"
printf '0x02' >"$GADGET/bDeviceSubClass"
printf '0x01' >"$GADGET/bDeviceProtocol"

mkdir -p "$GADGET/strings/0x409"
SERIAL=$(tr -d '\n' </etc/machine-id 2>/dev/null || true)
[ -n "$SERIAL" ] || SERIAL=oranju-zero2w
printf '%s' "$SERIAL" >"$GADGET/strings/0x409/serialnumber"
printf 'Oranju' >"$GADGET/strings/0x409/manufacturer"
printf 'Oranju USB Console and Network' >"$GADGET/strings/0x409/product"

mkdir -p "$CONFIG/strings/0x409"
printf 'ECM network and ACM console' >"$CONFIG/strings/0x409/configuration"
printf '250' >"$CONFIG/MaxPower"

mkdir -p "$GADGET/functions/ecm.usb0"
printf '02:1a:11:00:00:01' >"$GADGET/functions/ecm.usb0/host_addr"
printf '02:1a:11:00:00:02' >"$GADGET/functions/ecm.usb0/dev_addr"
mkdir -p "$GADGET/functions/acm.usb0"

ln -sfn "$GADGET/functions/ecm.usb0" "$CONFIG/ecm.usb0"
ln -sfn "$GADGET/functions/acm.usb0" "$CONFIG/acm.usb0"

# The UDC can appear shortly after this service starts. Sysfs attributes report
# a virtual nonzero size even when their contents are empty, so inspect the
# value instead of using test -s.
BOUND_UDC=$(cat "$GADGET/UDC" 2>/dev/null || true)
if [ -z "$BOUND_UDC" ]; then
	tries=0
	while [ "$tries" -lt 300 ]; do
		UDC=$(find /sys/class/udc -mindepth 1 -maxdepth 1 -printf '%f\n' 2>/dev/null | head -n 1)
		if [ -n "$UDC" ]; then
			# Rebinding also forces a fresh host-side enumeration after a warm
			# reboot or a cable that was attached during early boot.
			printf '' >"$GADGET/UDC" 2>/dev/null || true
			printf '%s' "$UDC" >"$GADGET/UDC"
			BOUND_UDC=$UDC
			break
		fi
		tries=$((tries + 1))
		sleep 0.1
	done
fi

if [ -z "$BOUND_UDC" ]; then
	log 'no USB device controller found'
	exit 1
fi

log "ECM usb0 and ACM ttyGS0 enabled on $BOUND_UDC"
trap - HUP INT TERM EXIT
