# Arcum V4 token-only Server enrollment v3

Generate a one-time Server token in the authenticated Bridge (read, write, expiration). New Server registration, identity creation, and generation binding are automatic. No manual key approval or resource registration. To renew, select the existing server when issuing a new token.

Run as root on a Linux x86_64 systemd server (curl, OpenSSL, xz, coreutils required):

```sh
( f=$(mktemp) && curl -fsSL https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment-v3/pull.sh -o "$f" && sh "$f" https://YOUR-BRIDGE:PORT; rc=$?; rm -f "$f"; exit $rc )
```

Paste the token into the private prompt after running the command. This recovery branch is staged; the main release must be updated and verified before this command uses the revised installer.

The managed installer sets up the non-root connector and a device-signed observation timer. It preserves device identity when upgrading an existing standard installation. Access expires at the selected token timestamp. The token is spent exactly once, and reconciliation of the original signed request is supported until expiry. Keep bearer tokens out of logs and shell history; the native client receives the token on stdin. Verify the installer commit and release key independently. Package SHA256 96b9146976e94a398b247bfe320e50d0dae04cb51c10fee8846a3e49e0a7d120. This release supports enrollment and passive observations; it does not install a remote execution daemon. Earlier v1/v2 enrollment packages are superseded.

## Enrollment lifecycle update

The native client submits the token to the control plane and reports the result of the claim. This staged wrapper does not infer idempotence or revocation from status text. The signed v3 binary and release key are unchanged; verify the native binary and control-plane behavior before relying on token rotation or revocation. The installer retains its existing verified release binary and active observation timer when the reuse checks succeed.

## Staged wrapper correction

This recovery branch stages a shell wrapper that forwards the native claim result and exit status without inferring revocation or idempotence from local status. The `pull.sh` hash is updated for the staged wrapper; its download URL still targets `main`, so this branch is not a deployable package until the corresponding release is published and independently qualified. The existing signed v3 binary and release key are unchanged.
