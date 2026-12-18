#!/usr/bin/env bash
# Isolated native application-contract gate. No live network listener.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# The bundled provider is a test fixture only. An external exact provider may be selected.
WEBDAV_STORAGE_ROOT="${WEBDAV_STORAGE_ROOT:-$ROOT/tests/deps/storage}"
WEBDAV_STORAGE_ROOT="$(cd "$WEBDAV_STORAGE_ROOT" && pwd)"
REXX="${WEBDAV_REXX:-${REXX:-$(command -v rexx || true)}}"
[[ -n "$REXX" && -x "$REXX" ]] || { echo 'FAIL ooRexx interpreter unavailable' >&2; exit 2; }
selected_rexx="$REXX"
REXX="$(readlink -f "$REXX")"
version="$("$REXX" -v 2>&1)"
profile="${WEBDAV_RUNTIME_PROFILE:-r13938}"
case "$profile" in
  r13938)
    grep -q 'Open Object Rexx Version 5.3.0 r13938' <<<"$version" || {
      echo "FAIL exact ooRexx 5.3.0 r13938 required; selected $REXX" >&2; exit 2;
    }
    ;;
  estate-beta-17d0d8c)
    [[ "$selected_rexx" == /opt/oorexx-5.3.0-beta-17d0d8c/bin/rexx ]] || {
      echo "FAIL estate beta interpreter path mismatch: $REXX" >&2; exit 2;
    }
    grep -q 'Open Object Rexx Version 5.3.0' <<<"$version" || {
      echo 'FAIL estate beta must report ooRexx 5.3.0' >&2; exit 2;
    }
    ;;
  *) echo "FAIL unknown runtime profile: $profile" >&2; exit 2 ;;
esac
echo "Runtime profile: $profile"
printf '%s\n' "$version"
sha256sum "$REXX"
(cd "$WEBDAV_STORAGE_ROOT" && sha256sum -c "$ROOT/DEPENDENCIES.sha256")
export REXX
# Test fixtures are isolated from the host's REXX_PATH and production providers.
export REXX_PATH="$ROOT/src:$ROOT/tests/support:$WEBDAV_STORAGE_ROOT/src:$WEBDAV_STORAGE_ROOT:$(dirname "$REXX")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
bash "$ROOT/tests/run.sh"
