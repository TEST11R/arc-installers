# V4 full-access server enrollment

Linux x86_64 signed enrollment client v2. Install or update under the dedicated connector account. Existing device state is preserved.

`curl -fsSL https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment-v2/pull.sh | sh -s -- https://YOUR-BRIDGE:PORT TOKEN`

For a prepared device, the operator issues a full-access one-time ticket bound to its existing public key. The command updates the client and claims the ticket, replacing only the authorized generation. For a fresh device, run without TOKEN to prepare the key first. `./run.sh enroll --server TOKEN` works after installation. The token grants all nine defined enrollment capabilities; live execution also requires native operation admission, registered adapters and the connector runtime. No production daemon is included here. Use the token on stdin with `run.sh enroll --server` to avoid shell history/argv exposure. Verify the installer commit and signature independently before use.
