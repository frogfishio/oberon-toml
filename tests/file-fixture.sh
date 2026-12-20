#!/bin/sh
# The runner owns only a fresh child of the supplied scratch directory.
set -eu
exe=$1
scratch=$2
work=$(mktemp -d "$scratch/toml-files.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
printf '%s\n' 'port = 8080' 'name = "alpha # not comment"' >"$work/good.toml"
i=0
while [ "$i" -lt 5000 ]; do printf '# padding\n' >>"$work/good.toml"; i=$((i + 1)); done
printf '%s\n' 'port = 8080' 'x = 1' 'port = 2' >"$work/bad.toml"
"$exe" "$work/good.toml" "$work/bad.toml" >"$work/out" 2>"$work/err" || { cat "$work/out" "$work/err"; exit 1; }
cat "$work/out" "$work/err"
grep -F 'live_records=0' "$work/err" >/dev/null
if grep -E 'live_records=[1-9]' "$work/err" >/dev/null; then exit 1; fi
rm -rf -- "$work"
[ ! -e "$work" ]
trap - EXIT HUP INT TERM
printf '%s\n' 'file fixture: pass'
