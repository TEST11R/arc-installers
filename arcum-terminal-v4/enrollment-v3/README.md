# Arcum V4 token-only Server enrollment v3

Generate a one-time Server token in the authenticated Bridge (read, write, expiration). New Server registration, identity creation, and generation binding are automatic. No manual key approval or resource registration. To renew, select the existing server when issuing a new token.

Run as root on a Linux x86_64 systemd server (curl, OpenSSL, xz, coreutils required):

```sh
curl -fsSL https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment-v3/pull.sh | sh -s -- https://YOUR-BRIDGE:PORT TOKEN
```

The managed installer sets up the non-root connector and a device-signed observation timer. It preserves device identity when upgrading an existing standard installation. Access expires at the selected token timestamp. The token is spent exactly once, and reconciliation of the original signed request is supported until expiry. Keep bearer tokens out of logs and shell history; the native client receives the token on stdin. Verify the installer commit and release key independently. Package SHA256 96b9146976e94a398b247bfe320e50d0dae04cb51c10fee8846a3e49e0a7d120. This release supports enrollment and passive observations; it does not install a remote execution daemon. Earlier v1/v2 enrollment packages are superseded.
