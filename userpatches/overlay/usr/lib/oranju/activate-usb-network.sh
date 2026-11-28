#!/bin/sh
# Activate the static/shared USB recovery network after NetworkManager starts.

set -eu

nmcli connection reload

tries=0
while [ "$tries" -lt 12 ]; do
	if ip link show usb0 >/dev/null 2>&1; then
		nmcli device set usb0 managed yes
		if nmcli --wait 5 connection up uuid cc706776-c17d-4c2d-b608-c61fc3bc7af2; then
			exit 0
		fi
	fi
	tries=$((tries + 1))
	sleep 1
done

echo "failed to activate Oranju USB network" >&2
exit 1
