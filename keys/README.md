# Chaves GPG (releases)

Coloque aqui apenas **material público** (opcional):

- `oranju.gpg` — chave pública para verificar `SHA256SUMS.asc`

Segredos de CI (nunca commitados):

| Secret | Uso |
|--------|-----|
| `ORANJU_GPG_PRIVATE_KEY` | Chave privada ASCII-armored |
| `ORANJU_GPG_PASSPHRASE` | Passphrase (se houver) |
| `ORANJU_GPG_KEY_ID` | Fingerprint / key id para `scripts/sign-release.sh` |

Verificação local:

```bash
gpg --import keys/oranju.gpg
cd /caminho/das/imagens
sha256sum -c SHA256SUMS
gpg --verify SHA256SUMS.asc SHA256SUMS
```
