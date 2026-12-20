#!/bin/sh
set -eu
cd "$(dirname "$0")"
: "${REXX:=rexx}"
: "${PORT:=18769}"
tmp=$(mktemp -d)
pid=
cleanup() {
  [ -z "$pid" ] || kill "$pid" 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT
"$REXX" test_model.rex
"$REXX" test_journal.rex "$tmp/model"
printf 'rf 1 52 END\npartial' > "$tmp/broken"
if BRAND_UI_JOURNAL="$tmp/broken" "$REXX" brandui.rex "$PORT" > "$tmp/broken-log" 2>&1; then
  echo 'FAIL corrupt journal accepted'; exit 1
fi
export BRAND_UI_JOURNAL="$tmp/ui"
start_ui() {
  : > "$tmp/log"
  "$REXX" brandui.rex "$PORT" > "$tmp/log" 2>&1 &
  pid=$!
  i=0
  until grep -q BRAND_UI_PREVIEW_READY "$tmp/log"; do
    kill -0 "$pid" 2>/dev/null || { cat "$tmp/log"; exit 1; }
    i=$((i+1))
    [ "$i" -lt 30 ] || { cat "$tmp/log"; exit 1; }
    sleep 1
  done
}
start_ui
url="http://127.0.0.1:$PORT"
curl --max-time 5 -fsS "$url/" > "$tmp/page"
grep -q 'Brand Builder' "$tmp/page"
curl --max-time 5 -fsS --data-urlencode 'id=rf' --data-urlencode 'name=Rasen <Falcon>' --data-urlencode 'revision=0' "$url/draft" > "$tmp/page"
grep -q 'Rasen &lt;Falcon&gt;' "$tmp/page"
status=$(curl --max-time 5 -sS -o "$tmp/page" -w '%{http_code}' -d 'id=rf&name=Stale&revision=0' "$url/draft")
[ "$status" = 409 ]
curl --max-time 5 -fsS -d 'id=rf&name=Updated&revision=1' "$url/draft" > "$tmp/page"
grep -q 'Draft revision 2' "$tmp/page"
status=$(curl --max-time 5 -sS -o "$tmp/page" -w '%{http_code}' "$url/publish")
[ "$status" = 404 ]
kill "$pid"
wait "$pid" 2>/dev/null || true
pid=
start_ui
curl --max-time 5 -fsS "$url/" > "$tmp/page"
grep -q 'Updated' "$tmp/page"
grep -q 'Draft revision 2' "$tmp/page"
echo 'PASS HTTP create, escape, conflict, update, restart recovery, publication refusal'
