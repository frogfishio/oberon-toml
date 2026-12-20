#!/bin/sh
"$1" 2>"$2"
status=$?
cat "$2" >&2
[ "$status" -eq 0 ] || exit "$status"
awk 'BEGIN { ok = 0; bad = 0 } { for (i = 1; i <= NF; i++) if ($i ~ /^live_records=/) { if ($i == "live_records=0") ok = 1; else bad = 1 } } END { exit !(ok && !bad) }' "$2"
