#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo="${ALCHEMY_REPO_ROOT:?Autobuilder must supply REPO_ROOT}"
src="$repo/packages/oorexx_terminal_machine"
before="$src/src/TN3270LiveSession.cls"
fixed="$here/src/TN3270LiveSession.cls"
# Refuse to overwrite a newer implementation. Allow identical already-fixed bytes.
if ! cmp -s "$before" "$fixed"; then
  test "$(git hash-object "$before")" = a62aa207927729c246acc223a84ee2c00760bf68
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  LC_ALL=C sed 's/\r/\\r/g' "$before" > "$tmp"
  cmp "$tmp" "$fixed"
fi
if LC_ALL=C grep -q $'\r' "$fixed"; then
  echo 'FAIL raw CR remains in Rexx source' >&2
  exit 1
fi
work=$(mktemp -d)
trap 'rm -rf "$work"; if [[ -n "${tmp:-}" ]]; then rm -f "$tmp"; fi' EXIT
cp "$src"/src/*.cls "$work/"
cp "$fixed" "$work/TN3270LiveSession.cls"
cp "$src/tests/test_tn3270_owner_surface.rex" "$work/"
for dep in alchemy_objects_v0.8 oorexx_crypto_v0.1 oorexx_journal_pointed_state_v0.1; do
  test -d "$repo/packages/$dep/src"
  export REXX_PATH="$repo/packages/$dep/src:${REXX_PATH:-}"
done
export REXX_PATH="$work:$REXX_PATH"
cd "$work"
rexx -v
rexxc TN3270LiveSession.cls "$work/session.orx"
rexxc test_tn3270_owner_surface.rex "$work/test.orx"
rexx test_tn3270_owner_surface.rex
echo 'PASS byte repair and offline ownership surface'
