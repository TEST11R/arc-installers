# Arcum Terminal V3 installers

Canonical distribution source for Arcum Terminal V3 installation and package-management bootstrap scripts. The native Rust application and connector remain in their application repository.

## Status

The existing `arcum.sh` at the repository root is the older fleet connector, not V3. Do not substitute it for the Rust connector.

`lab/enroll-connector.sh` is the Wave 026 first-enrollment test candidate copied from [Terminal source bbb9d05](https://github.com/TEST11R/arcum-terminal-v3/blob/bbb9d0506de5b67aee09bd12fbe3753470aee1ef/scripts/enroll-connector.sh). It requires a separately verified connector binary and test endpoint. It is not a one-line production installer, and it does not implement service installation, automatic token replacement or full-sudo enforcement. Do not run it against production.

The intended release entry point is `pull.sh`, subject to signed release verification, same-token idempotency, authenticated replacement and live qualification. It is not published yet.

Keep installation, update, uninstall and package bootstrap scripts here, grouped by application. Do not commit enrollment tokens, private keys, live configuration secrets or database credentials. Release only tested, version-pinned payloads. Internal application test/build scripts remain in the application repository.
