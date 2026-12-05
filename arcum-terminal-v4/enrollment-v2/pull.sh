#!/bin/sh
# Arcum V4 Linux x86_64 enrollment package. Install or update without replacing device identity.
set -eu
umask 077
[ "$(id -u)" -ne 0 ] || { echo "Run as a dedicated non-root connector account." >&2; exit 1; }
[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || { echo "Linux x86_64 required." >&2; exit 1; }
[ "$#" -ge 1 ] && [ "$#" -le 2 ] || { echo "Usage: pull.sh https://YOUR-BRIDGE:PORT [TOKEN]" >&2; exit 2; }
case "$1" in https://*) ;; *) echo "HTTPS origin required." >&2; exit 2;; esac
origin=$1
case "$origin" in *[!a-zA-Z0-9:/.-]*) echo "Use an HTTPS host and optional port." >&2; exit 2;; esac
case "${origin#https://}" in ""|*/*) echo "Use origin only, no path." >&2; exit 2;; esac
for cmd in curl openssl sha256sum xz; do command -v "$cmd" >/dev/null || { echo "Missing $cmd." >&2; exit 1; }; done
base="$HOME/.arcum-v4"
[ ! -L "$base" ] || exit 1
upgrade=no
if [ -e "$base" ]; then
 [ -d "$base" ] && [ -O "$base" ] && [ -d "$base/state" ] && [ ! -L "$base/state" ] || exit 1
 IFS= read -r installed_origin < "$base/origin"
 [ "$installed_origin" = "$origin" ] || { echo "Origin mismatch; no replacement." >&2; exit 1; }
 upgrade=yes
fi
stage=$(mktemp -d "$HOME/.arcum-v4-stage.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM
fetch(){ curl --disable --proto '=https' --noproxy '*' --fail --silent --show-error --max-time 120 "$REPO/$1" -o "$stage/$1"; }
REPO="https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment-v2"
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
printf '%s  %s\n' '7071964504d4d9bce20b07a3588c0ac2a5384216a4aa953dcd06cc96558d804e' "$stage/arcum-enroll.xz" | sha256sum -c -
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
if [ "$upgrade" = yes ]; then
 # Same filesystem atomic executable replacement, never touch state/ or origin.
 mv -T "$stage/arcum-enroll" "$base/arcum-enroll"
 mv -T "$stage/run.sh" "$base/run.sh"
else
 mv -T -n "$stage" "$base"
 [ ! -e "$stage" ] || { echo "Concurrent installation refused." >&2; exit 1; }
fi
echo "Installed: $base/run.sh"
if [ "$#" -eq 2 ]; then
 printf '%s\n' "$2" | "$base/run.sh" enroll --server
else
 "$base/run.sh" key
fi
