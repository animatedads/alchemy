#!/bin/sh
set -eu
cd "$(dirname "$0")"
: "${REXX:=rexx}"
: "${PORT:=18769}"
"$REXX" test_model.rex
log=$(mktemp)
page=$(mktemp)
pid=
trap '[ -z "$pid" ] || kill "$pid" 2>/dev/null || true; rm -f "$log" "$page"' EXIT
"$REXX" brandui.rex "$PORT" > "$log" 2>&1 &
pid=$!
i=0
until grep -q BRAND_UI_PREVIEW_READY "$log"; do
  kill -0 "$pid" 2>/dev/null || { cat "$log"; exit 1; }
  i=$((i+1))
  [ "$i" -lt 30 ] || { cat "$log"; exit 1; }
  sleep 1
done
url="http://127.0.0.1:$PORT"
curl --max-time 5 -fsS "$url/" > "$page"
grep -q 'Brand Builder' "$page"
curl --max-time 5 -fsS --data-urlencode 'id=rf' --data-urlencode 'name=Rasen <Falcon>' --data-urlencode 'revision=0' "$url/draft" > "$page"
grep -q 'Rasen &lt;Falcon&gt;' "$page"
status=$(curl --max-time 5 -sS -o "$page" -w '%{http_code}' -d 'id=rf&name=Stale&revision=0' "$url/draft")
[ "$status" = 409 ]
curl --max-time 5 -fsS -d 'id=rf&name=Updated&revision=1' "$url/draft" > "$page"
grep -q 'Draft revision 2' "$page"
curl --max-time 5 -fsS "$url/" > "$page"
grep -q 'Updated' "$page"
status=$(curl --max-time 5 -sS -o "$page" -w '%{http_code}' "$url/publish")
[ "$status" = 404 ]
echo 'PASS HTTP draft creation, escaping, conflict, update, read and publication refusal'
