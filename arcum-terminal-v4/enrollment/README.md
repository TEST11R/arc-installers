# Arcum Terminal V4 — native enrollment package (Linux x86_64 lab)

This is the native device identity/enrollment client, not a complete remote execution daemon. It has no database connection, root privileges, or legacy authentication path. The control plane must be running the native enrollment gateway. The installed package is isolated in `~/.arcum-v4` and will not overwrite an existing installation.

Install as a dedicated non-root user on Ubuntu 24.04 x86_64 (curl, OpenSSL, xz and coreutils required). Inspect the installer and verify the Git commit through an independently trusted channel before executing it:

```sh
curl -fsSL https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment/pull.sh | sh -s -- https://YOUR-BRIDGE:PORT
```

The installer prints the device public key. An authorized Ship operator must approve that exact device key against an existing server resource and issue a one-time native ticket (10 minutes). Then:

```sh
cd ~/.arcum-v4
./run.sh enroll --server TOKEN
./run.sh status
```

Prefer `./run.sh enroll --server` and enter the ticket via stdin to avoid storing a bearer in shell history or argv. No raw ticket is written to the device state. A pending request is retained; a lost reply must be reconciled using the same ticket and request while still valid, never by automatic reenrollment. First generation only; no replacement, daemon, monitoring, or PTY access is implied. The operator ticket ceiling is InventoryRead only.

Package SHA-256: `5d45d85d5c63ac44a95bcacd933df7a28c7870a55d5a8c9d93b31ba21001e3c2`. The compressed binary is split into 26 transport parts because the publication interface has bounded requests; the script reconstructs it, verifies its hash and Ed25519 signature before decompression and install. The release public key is embedded in the installer; trust must be anchored independently to the installer/commit. No private signing key, Ship credentials or server-side configuration is published. Build is laboratory-only, stripped debug-profile Rust executable. No full installer lifecycle or production qualification.
