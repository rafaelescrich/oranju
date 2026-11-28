# First boot sem senha na imagem

A imagem Oranju **não inclui senha de usuário**. Há dois caminhos:

## Headless (recomendado)

1. Grave a imagem no microSD.
2. Monte a partição **boot** (FAT).
3. Crie `authorized_keys` com sua chave pública:

```bash
cp ~/.ssh/id_ed25519.pub /mnt/boot/authorized_keys
```

4. Ligue a placa. O serviço `oranju-boot-keys`:
   - cria o usuário `oranju`
   - instala a chave
   - desativa autenticação por senha no SSH
   - remove o firstlogin interativo

5. Conecte:

```bash
ssh oranju@192.168.7.2  # USB-C
# ou: ssh oranju@<ip-da-rede>
```

O USB-C também expõe um console serial em `/dev/cu.usbmodem*` no macOS.
Veja [usb-gadget.md](usb-gadget.md).

6. Opcional: defina uma senha local para usar o Cockpit:

```bash
sudo passwd oranju
sudo rm /etc/sudoers.d/90-oranju-firstboot-passwd
```

7. Admin web: `https://<ip>:9090` (Cockpit).

## Console / HDMI + teclado

Sem `authorized_keys`, use o console local. O firstlogin Armbian pede criação de usuário/senha **interativamente**. SSH por senha está desligado na imagem; no console o Armbian ainda pode usar a senha inicial padrão até você concluir o firstlogin — por isso o caminho headless com chave é o recomendado.

## Wi-Fi no primeiro boot

Edite `/root/.not_logged_in_yet` no rootfs **depois** de gravar (ou use o exemplo em `/boot/oranju-firstboot.example`) com SSID/PSK. Não faça commit de PSK no repositório.

## cloud-init

Exemplo em `/boot/user-data.example`. No Armbian minimal o caminho suportado de primeira classe é `authorized_keys`; cloud-init é opcional se a imagem incluir o pacote.


## OrangeForge / OPI_CONFIG (0.2.0+)

Images from 0.2.0 include a FAT32 partition labeled `OPI_CONFIG` mounted at `/opi-config`.

OrangeForge Imager writes:

```text
/opi-config/config.json
/opi-config/config.sha256
```

On first boot, `orangeforge-firstboot` applies hostname, user, SSH keys, and Wi-Fi via NetworkManager.

You can also place `authorized_keys` on that FAT volume for the existing `oranju-boot-keys` path.
