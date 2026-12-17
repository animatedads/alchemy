#!/usr/bin/env bash
# Isolated native application-contract gate, no live network listener.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Autobuilder supplies ALCHEMY_REPO_ROOT. Local runs may select an explicit root.
if [[ -z "${WEBDAV_STORAGE_ROOT:-}" && -n "${ALCHEMY_REPO_ROOT:-}" ]]; then
  WEBDAV_STORAGE_ROOT="$ALCHEMY_REPO_ROOT/packages/oorexx_storage_fabric_v0.1-dev23-precision2"
fi
: "${WEBDAV_STORAGE_ROOT:?set WEBDAV_STORAGE_ROOT or ALCHEMY_REPO_ROOT}"
WEBDAV_STORAGE_ROOT="$(cd "$WEBDAV_STORAGE_ROOT" && pwd)"
# An explicitly selected interpreter takes precedence over the runner PATH.
REXX="${WEBDAV_REXX:-${REXX:-$(command -v rexx || true)}}"
[[ -n "$REXX" && -x "$REXX" ]] || { echo 'FAIL ooRexx interpreter unavailable' >&2; exit 2; }
REXX="$(readlink -f "$REXX")"
"$REXX" -v 2>&1 | grep -q 'Open Object Rexx Version 5.3.0 r13938' || { echo "FAIL exact ooRexx 5.3.0 r13938 required; selected $REXX (set WEBDAV_REXX)" >&2; exit 2; }
(cd "$WEBDAV_STORAGE_ROOT" && sha256sum -c "$ROOT/DEPENDENCIES.sha256")
export REXX
# No ambient REXX_PATH, sibling-tree discovery or vendored Storage provider.
# The fixture path is intentional: this gate does not claim live HTTPS or Queue.
export REXX_PATH="$ROOT/src:$ROOT/tests/support:$WEBDAV_STORAGE_ROOT/src:$WEBDAV_STORAGE_ROOT:$(dirname "$REXX")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
bash "$ROOT/tests/run.sh"
