# Terminal V4 server enrollment

In Terminal V4 Bridge, choose **Enroll server** and create the one-time token.
Use **Copy command** on the target server. It verifies and runs the single
enrollment script. Paste the token separately when the installer prompts; it
is not echoed. Never include the token in a command or save it in a shell file.

If you already downloaded the trusted enrollment script, run it as root for
the managed installation:

```sh
sh ./enroll.sh https://YOUR-BRIDGE:PORT
```

Linux x86_64, outbound HTTPS, curl, OpenSSL, xz, coreutils, and systemd are
required for managed installation. The script enrolls the server under a
dedicated non-root account and enables only signed observations after native
enrollment succeeds. Existing identity state is preserved. It does not install
Terminal Operations, Mini Horizon, or a remote execution worker. The native
client determines whether a claim succeeded and what happened.

[enroll.sh](enroll.sh) is the current enrollment entrypoint. Historical v3
payload locations remain available only for already pinned deployments.
