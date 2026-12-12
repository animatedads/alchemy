#!/usr/bin/env bash
# Host qualification only; inspect the actual emulator relay audit, not an application route.
set -euo pipefail
log=${1:?event log required}
mapfile -t audit < <(grep -F 'AUDIT RELAYS:' "$log")
if [[ ${#audit[@]} != 1 ]]; then echo 'FAIL expected exactly one relay audit' >&2; exit 1; fi
line=${audit[0]}
[[ $line =~ frames\ through\ an\ MU\ unlawful\ for\ their\ label:\ 0[[:space:]]*$ ]] || { echo 'FAIL unlawful relay audit' >&2; exit 1; }
[[ $line =~ MU-BRS=[1-9][0-9]*\(UK-RESIDENT\) ]] || { echo 'FAIL original UK relay not used' >&2; exit 1; }
[[ $line =~ MU-CAR=[1-9][0-9]*\(UK-RESIDENT\) ]] || { echo 'FAIL alternate UK relay not used' >&2; exit 1; }
if [[ $line =~ MU-ATL=[1-9][0-9]*\(UK-RESIDENT\) ]]; then echo 'FAIL UK frames traversed US relay' >&2; exit 1; fi
printf '%s\n' "$line"
echo 'PASS lawful original and alternate relays both used; no UK frames through US relay'
