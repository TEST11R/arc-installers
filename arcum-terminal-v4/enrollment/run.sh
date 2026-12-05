#!/bin/sh
set -eu
umask 077
BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
STATE="$BASE/state"
if [ "$(id -u)" -eq 0 ]; then echo "Use a dedicated non-root connector account." >&2; exit 1; fi
case "${1:-}" in
 key) [ "$#" -eq 1 ]; exec "$BASE/arcum-enroll" key "$STATE";;
 status) [ "$#" -eq 1 ]; exec "$BASE/arcum-enroll" status "$STATE";;
 enroll)
   [ "$#" -ge 2 ] && [ "$#" -le 3 ] && [ "$2" = --server ] || { echo "Usage: ./run.sh enroll --server [TOKEN]" >&2; exit 2; }
   IFS= read -r ORIGIN < "$BASE/origin"
   if [ "$#" -eq 3 ]; then
     printf '%s\n' "$3" | "$BASE/arcum-enroll" enroll "$STATE" "$ORIGIN"
   else
     exec "$BASE/arcum-enroll" enroll "$STATE" "$ORIGIN"
   fi;;
 *) echo "Usage: ./run.sh key | status | enroll --server [TOKEN]" >&2; exit 2;;
esac
