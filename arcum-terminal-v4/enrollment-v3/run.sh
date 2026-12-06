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
   [ "$#" -ge 2 ] && [ "$#" -le 3 ] && [ "$2" = --server ] || { echo "Usage: ./run.sh enroll --server TOKEN" >&2; exit 2; }
   IFS= read -r ORIGIN < "$BASE/origin"
   before=$("$BASE/arcum-enroll" status "$STATE" 2>/dev/null) || before=
   # Only a successful native claim can establish replay or rotation.
   if [ "$#" -eq 3 ]; then
     result=$(printf '%s\n' "$3" | "$BASE/arcum-enroll" enroll "$STATE" "$ORIGIN") || exit $?
   else
     result=$("$BASE/arcum-enroll" enroll "$STATE" "$ORIGIN") || exit $?
   fi
   after=$("$BASE/arcum-enroll" status "$STATE")
   if [ -n "$before" ] && [ "$before" = "$after" ]; then
     echo "This system is already enrolled in this Ship."
   else
     printf '%s\n' "$result"
     if [ -n "$before" ]; then
       case "$result" in *"Previous enrollment authority revoked"*) :;; *) echo "Previous enrollment authority revoked; new token applied.";; esac
     fi
   fi;;
 *) echo "Usage: ./run.sh status | enroll --server TOKEN | observe" >&2; exit 2;;
esac
