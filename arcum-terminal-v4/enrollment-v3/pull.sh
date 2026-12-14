#!/bin/sh
# Arcum V4 signed token-only Server enrollment, Linux x86_64.
set -eu
umask 077
[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || { echo "Linux x86_64 required." >&2; exit 1; }
[ "$#" -eq 1 ] || { echo "Usage: pull.sh HTTPS_ORIGIN (token on stdin)" >&2; exit 2; }
origin=$1
if [ -t 0 ]; then
 command -v stty >/dev/null || { echo "stty required for private token entry." >&2; exit 1; }
 terminal_state=$(stty -g < /dev/tty) || exit 1
 restore_terminal() { stty "$terminal_state" < /dev/tty; }
 trap 'restore_terminal' 0
 trap 'exit 1' HUP INT TERM
 stty -echo < /dev/tty
 printf 'Paste installer token: ' >&2
 IFS= read -r token
 restore_terminal
 trap - 0 HUP INT TERM
 printf '\n' >&2
else
 IFS= read -r token
fi
case "$origin" in https://*) ;; *) echo "HTTPS origin required." >&2; exit 2;; esac
case "$origin" in *[!a-zA-Z0-9:/.-]*) echo "Use an HTTPS host and optional port." >&2; exit 2;; esac
case "${origin#https://}" in ""|*/*) echo "Use origin only." >&2; exit 2;; esac
# Reject malformed input before installation. All actual authority resides in SSDB.
printf '%s\n' "$token" | grep -Eq '^[a-f0-9-]{36}\.[a-f0-9]{64}$' || { echo "Invalid token format." >&2; exit 2; }
for cmd in curl openssl sha256sum xz; do command -v "$cmd" >/dev/null || { echo "Missing $cmd." >&2; exit 1; }; done
REPO=https://raw.githubusercontent.com/TEST11R/arc-installers/main/arcum-terminal-v4/enrollment-v3
if [ "$(id -u)" -eq 0 ]; then
 command -v systemctl >/dev/null || { echo "systemd required for managed installation." >&2; exit 1; }
 home=/var/lib/arcum-v4-agent
 if ! getent passwd arcumv4agent >/dev/null; then
   useradd --system --home-dir "$home" --shell /usr/sbin/nologin arcumv4agent
 fi
 [ "$(id -u arcumv4agent)" -ne 0 ] || exit 1
 [ ! -L "$home" ] || exit 1
 install -d -m 700 -o arcumv4agent -g "$(id -gn arcumv4agent)" "$home"
 # Fetch and run installer as the non-root connector account.
 printf '%s\n' "$token" | runuser -u arcumv4agent -- env HOME="$home" sh -c '
   set -eu
   umask 077
   p=$(mktemp "$HOME/.arcum-pull.XXXXXX")
   trap '\''rm -f "$p"'\'' EXIT
   curl --disable --proto "=https" --noproxy "*" --fail --silent --show-error --max-time 60 "$1/pull.sh" -o "$p"
   sh "$p" "$2"
 ' sh "$REPO" "$origin"
 # A successful signed claim is required before enabling the observation timer.
 if systemctl is-enabled --quiet arcum-v4-observe.timer && systemctl is-active --quiet arcum-v4-observe.timer; then
   echo "Existing observation timer retained."
   exit 0
 fi
 cat > /etc/systemd/system/arcum-v4-observe.service <<'UNIT'
[Unit]
Description=Arcum V4 device-signed server observations
After=network-online.target
[Service]
Type=oneshot
User=arcumv4agent
NoNewPrivileges=yes
PrivateTmp=yes
ProtectSystem=strict
ProtectHome=yes
ReadWritePaths=/var/lib/arcum-v4-agent/.arcum-v4/state
ExecStart=/var/lib/arcum-v4-agent/.arcum-v4/run.sh observe
TimeoutStartSec=40
UNIT
 cat > /etc/systemd/system/arcum-v4-observe.timer <<'UNIT'
[Unit]
Description=Arcum V4 periodic signed observations
[Timer]
OnBootSec=30s
OnUnitInactiveSec=60s
AccuracySec=5s
[Install]
WantedBy=timers.target
UNIT
 systemctl daemon-reload
 systemctl enable --now arcum-v4-observe.timer
 echo "Managed observation timer installed."
 exit 0
fi
base="$HOME/.arcum-v4"
[ ! -L "$base" ] || exit 1
upgrade=no
if [ -e "$base" ]; then
 [ -d "$base" ] && [ -O "$base" ] && [ -d "$base/state" ] && [ ! -L "$base/state" ] || exit 1
 IFS= read -r installed_origin < "$base/origin"
 [ "$installed_origin" = "$origin" ] || { echo "Origin mismatch." >&2; exit 1; }
 upgrade=yes
fi
stage=$(mktemp -d "$HOME/.arcum-v4-stage.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM
fetch(){ curl --disable --proto '=https' --noproxy '*' --fail --silent --show-error --max-time 120 "$REPO/$1" -o "$stage/$1"; }
# Reuse a byte-identical signed release. Only refresh a changed script.
if [ "$upgrade" = yes ] && [ -f "$base/arcum-enroll" ] && [ ! -L "$base/arcum-enroll" ] &&
   printf '%s  %s\n' '8322a721c2e1407f5187549d5005f4cf63b462fe8fa072263ec37bc8decdb32b' "$base/arcum-enroll" | sha256sum -c --status; then
 if [ ! -f "$base/run.sh" ] || [ -L "$base/run.sh" ] ||
    ! printf '%s  %s\n' 'bbe07aade9299a5b7d53fe2b9647431dc2268bffa0a6ed9a5207d2c1c2357627' "$base/run.sh" | sha256sum -c --status; then
   fetch run.sh
   printf '%s  %s\n' 'bbe07aade9299a5b7d53fe2b9647431dc2268bffa0a6ed9a5207d2c1c2357627' "$stage/run.sh" | sha256sum -c -
   chmod 700 "$stage/run.sh"
   mv -T "$stage/run.sh" "$base/run.sh"
 fi
 printf '%s\n' "$token" | "$base/run.sh" enroll --server
 "$base/run.sh" status
 exit 0
fi
mkdir "$stage/parts"
: > "$stage/arcum-enroll.xz"
for n in $(seq -f "%03g" 0 27); do
 fetch "parts/$n"
 cat "$stage/parts/$n" >> "$stage/arcum-enroll.xz"
done
rm -rf -- "$stage/parts"
fetch arcum-enroll.xz.sig
fetch run.sh
printf '%s  %s\n' '96b9146976e94a398b247bfe320e50d0dae04cb51c10fee8846a3e49e0a7d120' "$stage/arcum-enroll.xz" | sha256sum -c -
printf '%s  %s\n' 'bbe07aade9299a5b7d53fe2b9647431dc2268bffa0a6ed9a5207d2c1c2357627' "$stage/run.sh" | sha256sum -c -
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
 mv -T "$stage/arcum-enroll" "$base/arcum-enroll"
 mv -T "$stage/run.sh" "$base/run.sh"
else
 mv -T -n "$stage" "$base"
 [ ! -e "$stage" ] || { echo "Concurrent installation refused." >&2; exit 1; }
fi
# Pass the bearer to the native client via stdin; no raw token is retained.
printf '%s\n' "$token" | "$base/run.sh" enroll --server
"$base/run.sh" status
echo "Installed: $base/run.sh"
