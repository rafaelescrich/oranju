# USB-C recovery connection

Oranju 0.3.0 and later expose the Orange Pi Zero 2W USB-C peripheral port as
two functions:

- CDC ECM Ethernet, supported natively by macOS and Linux
- CDC ACM serial console (`ttyGS0` on the board)

The board uses `192.168.7.2/24`. NetworkManager's shared mode gives the host
an address on the same subnet, so after boot the normal connection is:

```bash
ssh oranju@192.168.7.2
```

The boot service explicitly loads the H618 `musb_hdrc` and `sunxi` controller
modules before binding the gadget. If the device controller is delayed during
early boot, systemd retries the service until it becomes available.

The binding check reads the UDC sysfs attribute itself. Sysfs can report a
nonzero virtual file size while the attribute value is empty; testing the file
size previously allowed the service to exit without binding the gadget to the
available `musb-hdrc.4.auto` controller.

SSH remains key-only. Put the public key in `authorized_keys` on the
`OPI_CONFIG` partition before booting.

On macOS, the serial function appears as `/dev/cu.usbmodem*`. Connect at
115200 baud:

```bash
screen /dev/cu.usbmodem* 115200
```

The USB serial console is also useful before network provisioning is complete.
If neither function appears, verify that the cable carries data and is attached
to the Zero 2W USB-C peripheral/power socket.
