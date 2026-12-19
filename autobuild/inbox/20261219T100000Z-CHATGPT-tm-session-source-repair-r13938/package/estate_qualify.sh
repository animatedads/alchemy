#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo="${ALCHEMY_REPO_ROOT:?REPO_ROOT required}"
src="$repo/packages/oorexx_terminal_machine"
before="$src/src/TN3270LiveSession.cls"
fixed="$here/src/TN3270LiveSession.cls"
if ! cmp -s "$before" "$fixed"; then
  case "$(git hash-object "$before")" in
    a62aa207927729c246acc223a84ee2c00760bf68|56e20f12914d66e8453b41fbadd05d2b5f5af0e9) ;;
    *) echo "FAIL unexpected source baseline" >&2; exit 1 ;;
  esac
fi
if LC_ALL=C grep -q $'\r' "$fixed"; then echo "FAIL raw CR" >&2; exit 1; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$src"/src/*.cls "$work/"
cp "$fixed" "$work/TN3270LiveSession.cls"
cp "$src/tests/test_tn3270_owner_surface.rex" "$work/"
cp "$here/tests/test_tn3270_offline_failure.rex" "$work/"
for dep in alchemy_objects_v0.8 oorexx_crypto_v0.1 oorexx_journal_pointed_state_v0.1; do
  test -d "$repo/packages/$dep/src"
  export REXX_PATH="$repo/packages/$dep/src:${REXX_PATH:-}"
done
export REXX_PATH="$work:$REXX_PATH"
cd "$work"
rexx -v
rexxc TN3270LiveSession.cls "$work/session.orx"
rexxc test_tn3270_offline_failure.rex "$work/failure.orx"
rexx test_tn3270_owner_surface.rex
rexx test_tn3270_offline_failure.rex
