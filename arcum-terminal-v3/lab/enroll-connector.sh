#!/bin/sh
# Installation-time exchange only. The persistent connector identity is native Rust.
# The binary must already be obtained from a trusted release and verified by the operator.
# Usage: enroll-connector.sh HTTPS_BASE VERIFIED_BINARY PRIVATE_STATE_DIR NAME CAPABILITY...
# Provide the one-time enrollment ticket on stdin, not on the command line.
set -eu
umask 077
[ "$#" -ge 5 ] || { echo 'usage: enroll-connector.sh https://HOST /absolute/binary /absolute/state NAME CAP...' >&2; exit 2; }
base=$1; bin=$2; state=$3; name=$4; shift 4
case "$base" in https://*) ;; *) echo 'HTTPS required' >&2; exit 2;; esac
case "$bin:$state" in /*:/*) ;; *) echo 'absolute paths required' >&2; exit 2;; esac
[ -x "$bin" ] || { echo 'verified connector binary required' >&2; exit 2; }
# Never replace existing enrollment state automatically.
[ ! -e "$state/enrollment.v1.json" ] || { echo 'already enrolled' >&2; exit 2; }
if [ ! -d "$state" ]; then mkdir -m 700 "$state"; fi
if [ ! -e "$state/inventory-signing-key.v1" ]; then "$bin" inventory-key-init "$state" >/dev/null; fi
# Keep the request out of argv and the filesystem. The Rust CLI validates the
# ticket and signs the exact requested capabilities. No direct database access.
# A pipe's status alone is insufficient; use a FIFO-free one-shot exchange with
# the response captured in a private temporary directory (no ticket stored).
response=$(mktemp "$state/.receipt.XXXXXX")
trap 'rm -f "$response"' EXIT HUP INT TERM
"$bin" enrollment-request "$state" "$name" "$@" | curl --noproxy '*' --proto '=https' --tlsv1.3 --fail --silent --show-error --max-time 60 --header 'Content-Type: application/json' --data-binary @- --output "$response" "${base%/}/v1/connector/enroll"
"$bin" enrollment-save "$state" < "$response"
