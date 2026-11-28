#!/usr/bin/env bash
# Oranju extension: add FAT32 partition labeled OPI_CONFIG for OrangeForge provisioning.
#
# Layout (MSDOS):
#   p1 rootfs (ext4)  — existing Armbian root
#   p2 OPI_CONFIG (FAT32, 128 MiB) — host-readable first-boot config

declare -g OPI_CONFIG_SIZE_MIB="${OPI_CONFIG_SIZE_MIB:-128}"

function prepare_image_size__oranju_opi_config() {
	display_alert "Oranju" "Reserving ${OPI_CONFIG_SIZE_MIB} MiB for OPI_CONFIG FAT partition" "info"
	declare -g USE_HOOK_FOR_PARTITION=yes
	EXTRA_ROOTFS_MIB_SIZE=$((${EXTRA_ROOTFS_MIB_SIZE:-0} + OPI_CONFIG_SIZE_MIB + 4))
}

function create_partition_table__oranju_opi_config() {
	local raw="${SDCARD}.raw"
	local total_bytes total_mib root_size start_opi
	total_bytes=$(stat -c%s "${raw}" 2>/dev/null || stat -f%z "${raw}")
	total_mib=$((total_bytes / 1024 / 1024))
	root_size=$((total_mib - OFFSET - OPI_CONFIG_SIZE_MIB))
	start_opi=$((OFFSET + root_size))

	if [[ "${root_size}" -lt 512 ]]; then
		exit_with_error "OPI_CONFIG layout leaves rootfs too small" "${root_size} MiB"
	fi

	display_alert "Oranju partition table" "rootfs=${root_size}MiB OPI_CONFIG=${OPI_CONFIG_SIZE_MIB}MiB @ ${start_opi}MiB" "info"

	# type=83 Linux, type=0c W95 FAT32 (LBA) — readable on macOS/Windows/Linux
	{
		echo "label: dos"
		echo "1 : start=${OFFSET}MiB, size=${root_size}MiB, type=83"
		echo "2 : start=${start_opi}MiB, size=${OPI_CONFIG_SIZE_MIB}MiB, type=0c"
	} | run_host_command_logged /armbian/userpatches/sfdisk-wsl "${raw}" || exit_with_error "OPI_CONFIG sfdisk failed"
}

function format_partitions__oranju_opi_config() {
	local opidev="${LOOP}p2"
	display_alert "Oranju" "Formatting OPI_CONFIG on ${opidev}" "info"
	check_loop_device "${opidev}"
	run_host_command_logged mkfs.fat -F32 -n OPI_CONFIG "${opidev}"

	mkdir -p "${MOUNT}/opi-config"
	run_host_command_logged mount "${opidev}" "${MOUNT}/opi-config"
	mkdir -p "${MOUNT}/opi-config/logs" "${MOUNT}/opi-config/status" "${MOUNT}/opi-config/opi-config"

	# Placeholder so the volume is non-empty and paths exist for the imager.
	cat > "${MOUNT}/opi-config/README.txt" <<'EOF'
Oranju / OrangeForge provisioning partition (OPI_CONFIG)

Place config.json here (written by OrangeForge Imager), then boot the board.
Logs: logs/firstboot.log
Status: status/firstboot.json
Optional: authorized_keys (also applied by oranju-boot-keys)
EOF

	echo "LABEL=OPI_CONFIG /opi-config vfat defaults,utf8,umask=0077,x-systemd.device-timeout=10 0 2" >> "${SDCARD}/etc/fstab"
	display_alert "Oranju" "OPI_CONFIG mounted at /opi-config and added to fstab" "info"
}
