#!/bin/bash
# Verified staged archive only; no download, extracted XML file, or DB write.
set -euo pipefail
if [[ $# != 5 && $# != 6 ]]; then
  echo 'usage: audit_bzip2.sh ARCHIVE COMPRESSED_SHA256 SNAPSHOT_DATE OFFICIAL_DUMP_URL MAX_EXPANDED_BYTES [MAX_QUARANTINED=0]' >&2
  exit 2
fi
path=$(realpath -- "$1")
digest=$2
budget=${6-0}
[[ "$budget" =~ ^(0|[1-9][0-9]{0,2}|1000)$ ]] || { echo 'invalid quarantine budget' >&2; exit 2; }
export WIKI_MAX_QUARANTINED="$budget"
[[ -f "$path" && "$digest" =~ ^[0-9a-f]{64}$ && "$5" =~ ^[1-9][0-9]{0,19}$ ]] || { echo 'invalid archive argument' >&2; exit 2; }
actual=$(sha256sum < "$path")
[[ ${actual%% *} == "$digest" ]] || { echo 'SHA256 mismatch; import not started' >&2; exit 3; }
export WIKI_BZIP2_SHA256="$digest" WIKI_SNAPSHOT="$3" WIKI_SOURCE_URL="$4" WIKI_MAX_BYTES="$5"
cd "$(dirname "$0")"
diag=$(mktemp)
trap 'rm -f -- "$diag"' EXIT
# Hold the tiny aggregate until both processes finish; bzip2 may report
# trailing non-member bytes as a warning with status zero.
if ! result=$(bzip2 -dc -- "$path" 2>"$diag" | rexx audit_stream.rex); then
  cat "$diag" >&2
  echo 'archive or XML stream failed; no audit result' >&2
  exit 4
fi
if [[ -s "$diag" ]]; then
  cat "$diag" >&2
  exit 4
fi
printf '%s\n' "$result"
