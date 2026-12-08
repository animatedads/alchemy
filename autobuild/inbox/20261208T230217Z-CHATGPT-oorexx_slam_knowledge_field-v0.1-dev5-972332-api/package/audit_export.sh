#!/bin/sh
# Offline, read-only preflight. Supply an IMMUTABLE staged XML file and
# the independently admitted SHA256 of the uncompressed XML bytes.
# This is not a downloader or a deployment/security authorisation path.
set -eu
if [ "$#" -ne 4 ] && [ "$#" -ne 5 ]; then
  echo 'usage: audit_export.sh XML_PATH XML_SHA256 SNAPSHOT_DATE OFFICIAL_DUMP_URL [MAX_QUARANTINED=0]' >&2
  exit 2
fi
path=$(realpath -- "$1")
digest=$2
snapshot=$3
url=$4
budget=${5-0}
case "$budget" in 0|[1-9]|[1-9][0-9]|[1-9][0-9][0-9]|1000) ;; *) echo 'invalid quarantine budget' >&2; exit 2;; esac
export WIKI_MAX_QUARANTINED="$budget"
case "$digest" in *[!0123456789abcdef]*|'') echo 'invalid SHA256' >&2; exit 2;; esac
[ "${#digest}" -eq 64 ] || { echo 'invalid SHA256 length' >&2; exit 2; }
[ -f "$path" ] || { echo 'regular XML file required' >&2; exit 2; }
actual=$(sha256sum < "$path")
actual=${actual%% *}
if [ "$actual" != "$digest" ]; then
  echo 'SHA256 mismatch; import not started' >&2
  exit 3
fi
export WIKI_XML_PATH="$path" WIKI_XML_SHA256="$digest" WIKI_SNAPSHOT="$snapshot" WIKI_SOURCE_URL="$url"
cd "$(dirname "$0")"
exec rexx audit_export.rex
