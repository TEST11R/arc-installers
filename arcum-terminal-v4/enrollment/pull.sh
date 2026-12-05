#!/bin/sh
# Arcum V4 Linux x86_64 enrollment package. Fresh non-root install only.
set -eu
umask 077
[ "$(id -u)" -ne 0 ] || { echo "Run as a dedicated non-root connector account." >&2; exit 1; }
[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || { echo "Linux x86_64 required." >&2; exit 1; }
[ "$#" -eq 1 ] || { echo "Usage: pull.sh https://YOUR-BRIDGE:PORT" >&2; exit 2; }
case "$1" in https://*) ;; *) echo "HTTPS origin required." >&2; exit 2;; esac
origin=$1
case "$origin" in *[!a-zA-Z0-9:/.-]*) echo "Use an HTTPS host and optional port." >&2; exit 2;; esac
case "${origin#https://}" in ""|*/*) echo "Use origin only, no path." >&2; exit 2;; esac
for cmd in curl openssl sha256sum xz; do command -v "$cmd" >/dev/null || { echo "Missing $cmd." >&2; exit 1; }; done
base="$HOME/.arcum-v4"
[ ! -e "$base" ] && [ ! -L "$base" ] || { echo "Existing install: use its run.sh; no replacement." >&2; exit 1; }
stage=$(mktemp -d "$HOME/.arcum-v4-stage.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM
fetch(){ curl --disable --proto '=https' --noproxy '*' --fail --silent --show-error --max-time 120 "$REPO/$1" -o "$stage/$1"; }
REPO="https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment"
mkdir "$stage/parts"
: > "$stage/arcum-enroll.xz"
for n in $(seq -f "%03g" 0 25); do
 fetch "parts/$n"
 cat "$stage/parts/$n" >> "$stage/arcum-enroll.xz"
done
rm -rf -- "$stage/parts"
fetch arcum-enroll.xz.sig
fetch run.sh
# Hashes and signer are baked into this script. Trust the script at the
# independently verified Git commit; do not treat same-origin downloads as
# an independently trusted key source.
printf '%s  %s\n' '5d45d85d5c63ac44a95bcacd933df7a28c7870a55d5a8c9d93b31ba21001e3c2' "$stage/arcum-enroll.xz" | sha256sum -c -
printf '%s  %s\n' '11ebb044ded16d166c71fc226505d0c6c1cee4c6fc396cf38daab66524fec779' "$stage/run.sh" | sha256sum -c -
cat > "$stage/release.pub" <<'PEM'
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAxrbs35+0yTDI3FVpq/Da2Yok9lavT0H+3QKejTyeHgE=
-----END PUBLIC KEY-----
PEM
openssl pkeyutl -verify -pubin -inkey "$stage/release.pub" -rawin -in "$stage/arcum-enroll.xz" -sigfile "$stage/arcum-enroll.xz.sig" >/dev/null
xz -dc "$stage/arcum-enroll.xz" > "$stage/arcum-enroll"
chmod 700 "$stage/arcum-enroll" "$stage/run.sh"
printf '%s\n' "$origin" > "$stage/origin"
rm -f "$stage/arcum-enroll.xz" "$stage/arcum-enroll.xz.sig" "$stage/release.pub"
# No overwrite: GNU mv no-clobber and verify that staging was moved.
mv -T -n "$stage" "$base"
[ ! -e "$stage" ] || { echo "Concurrent installation refused." >&2; exit 1; }
trap - EXIT HUP INT TERM
echo "Installed: $base/run.sh"
"$base/run.sh" key
