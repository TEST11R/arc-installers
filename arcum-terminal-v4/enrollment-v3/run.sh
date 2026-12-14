#!/bin/sh
set -eu
umask 077
BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
STATE="$BASE/state"
if [ "$(id -u)" -eq 0 ]; then echo "Use pull.sh for privileged installation." >&2; exit 1; fi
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
