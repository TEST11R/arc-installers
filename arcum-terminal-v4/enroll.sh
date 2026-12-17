#!/bin/sh
# Arcum Terminal V4 signed server enrollment only; no remote execution components.
set +x
set +a
unset token
set -eu
umask 077
[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || { echo "Linux x86_64 required." >&2; exit 1; }
[ "$#" -eq 1 ] || { echo "Usage: sh enroll.sh HTTPS_ORIGIN (token prompt/stdin; never an argument)" >&2; exit 2; }
origin=$1
# No side effects before validating the requested Bridge origin.
case "$origin" in https://*) ;; *) echo "HTTPS origin required." >&2; exit 2;; esac
case "$origin" in *[!a-zA-Z0-9:/.-]*) echo "Use an HTTPS host and optional port." >&2; exit 2;; esac
case "${origin#https://}" in ""|*/*) echo "Use origin only." >&2; exit 2;; esac
if [ "$(id -u)" -eq 0 ]; then
 [ -f "$0" ] && [ ! -L "$0" ] || {
   echo "Save this enrollment script to a regular file before managed installation." >&2
   exit 2
 }
fi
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
# Reject malformed input before installation. All actual authority resides in SSDB.
printf '%s\n' "$token" | grep -Eq '^[a-f0-9-]{36}\.[a-f0-9]{64}$' || { echo "Invalid token format." >&2; exit 2; }
for cmd in curl openssl sha256sum xz; do command -v "$cmd" >/dev/null || { echo "Missing $cmd." >&2; exit 1; }; done
REPO=https://raw.githubusercontent.com/TEST11R/arc-installers/c76d4fff3560fc76e2fb9e6735b472043805ac96/arcum-terminal-v4/enrollment-v3
if [ "$(id -u)" -eq 0 ]; then
 command -v systemctl >/dev/null || { echo "systemd required for managed installation." >&2; exit 1; }
 home=/var/lib/arcum-v4-agent
 if ! getent passwd arcumv4agent >/dev/null; then
   useradd --system --home-dir "$home" --shell /usr/sbin/nologin arcumv4agent
 fi
 [ "$(id -u arcumv4agent)" -ne 0 ] || exit 1
 [ ! -L "$home" ] || exit 1
 install -d -m 700 -o arcumv4agent -g "$(id -gn arcumv4agent)" "$home"
 # Run this same, already selected script as the non-root connector.
 # The copy contains public wrapper code only, never the bearer.
 launcher=$(mktemp -d /tmp/arcum-v4-launch.XXXXXX)
 trap 'rm -f -- "$launcher/enroll.sh"; rmdir -- "$launcher"' EXIT
 trap 'exit 1' HUP INT TERM
 group=$(id -gn arcumv4agent)
 chown "root:$group" "$launcher"
 chmod 750 "$launcher"
 install -m 440 -o root -g "$group" -- "$0" "$launcher/enroll.sh"
 printf '%s\n' "$token" | runuser -u arcumv4agent -- env HOME="$home" sh "$launcher/enroll.sh" "$origin"
 unset token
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
stage_runner() {
 cat > "$stage/run.sh" <<'ARCM_V4_ENROLLMENT_RUNNER'
#!/bin/sh
set -eu
umask 077
BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
STATE="$BASE/state"
if [ "$(id -u)" -eq 0 ]; then echo "Run enroll.sh for managed Terminal V4 enrollment." >&2; exit 1; fi
case "${1:-}" in
 status) [ "$#" -eq 1 ]; exec "$BASE/arcum-enroll" status "$STATE";;
 observe) [ "$#" -eq 1 ]; status=$("$BASE/arcum-enroll" status "$STATE"); case "$status" in *InventoryRead*) exec "$BASE/arcum-enroll" observe "$STATE";; *) echo "Observation not authorized by token."; exit 0;; esac;;
 enroll)
   [ "$#" -eq 2 ] && [ "$2" = --server ] || { echo "Usage: ./run.sh enroll --server (token on stdin)" >&2; exit 2; }
   IFS= read -r ORIGIN < "$BASE/origin"
   # The native client reads the token from stdin and reports the claim result.
   exec "$BASE/arcum-enroll" enroll "$STATE" "$ORIGIN";;
 *) echo "Usage: ./run.sh status | enroll --server | observe" >&2; exit 2;;
esac
ARCM_V4_ENROLLMENT_RUNNER
 printf '%s  %s\n' '35788acda3a471ab8b071c1cb82c62ee71d8fc52cc2cdb48da0cb4eb316605cd' "$stage/run.sh" | sha256sum -c --status
}
# Reuse a byte-identical signed release. Only refresh a changed script.
if [ "$upgrade" = yes ] && [ -f "$base/arcum-enroll" ] && [ ! -L "$base/arcum-enroll" ] &&
   printf '%s  %s\n' '8322a721c2e1407f5187549d5005f4cf63b462fe8fa072263ec37bc8decdb32b' "$base/arcum-enroll" | sha256sum -c --status; then
 if [ ! -f "$base/run.sh" ] || [ -L "$base/run.sh" ] ||
    ! printf '%s  %s\n' '35788acda3a471ab8b071c1cb82c62ee71d8fc52cc2cdb48da0cb4eb316605cd' "$base/run.sh" | sha256sum -c --status; then
   stage_runner
   chmod 700 "$stage/run.sh"
   mv -T "$stage/run.sh" "$base/run.sh"
 fi
 printf '%s\n' "$token" | "$base/run.sh" enroll --server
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
stage_runner
printf '%s  %s\n' '96b9146976e94a398b247bfe320e50d0dae04cb51c10fee8846a3e49e0a7d120' "$stage/arcum-enroll.xz" | sha256sum -c --status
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
