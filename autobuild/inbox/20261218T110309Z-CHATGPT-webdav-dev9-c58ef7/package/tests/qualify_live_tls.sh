#!/usr/bin/env bash
set -euo pipefail

HTTPS_SHA='d38ddd049e5d8f5683e4ebf09e09a870c9c562bd3663db32950df711f7040fbe'
: "${HTTPS_ZIP:?set HTTPS_ZIP to exact HTTPS v0.4.8 archive}"
: "${OOREXX:?set OOREXX to the ooRexx r13938 prefix}"
: "${FOREIGN_RUNTIME_ROOT:?set FOREIGN_RUNTIME_ROOT to exact v0.17.1 root}"
: "${WEBDAV_STORAGE_ROOT:?set WEBDAV_STORAGE_ROOT to exact Storage dev23-precision2 root}"
HERE="$(cd "$(dirname "$0")" && pwd)"
WEBDAV_ROOT="$(cd "$HERE/.." && pwd)"
WEBDAV_STORAGE_ROOT="$(cd "$WEBDAV_STORAGE_ROOT" && pwd)"
REXX="$OOREXX/bin/rexx"
[[ -x "$REXX" ]] || { echo "FAIL missing $REXX" >&2; exit 2; }
"$REXX" -v 2>&1 | grep -q 'Open Object Rexx Version 5.3.0 r13938' || { echo 'FAIL exact r13938 required' >&2; exit 2; }
[[ -f "$FOREIGN_RUNTIME_ROOT/rexx/foreign.cls" ]] || { echo 'FAIL Foreign Runtime missing' >&2; exit 2; }
actual_https="$(sha256sum "$HTTPS_ZIP" | awk '{print $1}')"
[[ "$actual_https" == "$HTTPS_SHA" ]] || { echo "FAIL HTTPS SHA $actual_https" >&2; exit 2; }
(cd "$WEBDAV_ROOT" && sha256sum -c SHA256SUMS.txt >/dev/null)
(cd "$WEBDAV_STORAGE_ROOT" && sha256sum -c "$WEBDAV_ROOT/DEPENDENCIES.sha256")
tmp="$(mktemp -d)"
pids=()
cleanup(){
  for p in "${pids[@]:-}"; do kill "$p" 2>/dev/null || true; done
  for _ in $(seq 1 20); do
    alive=0
    for p in "${pids[@]:-}"; do kill -0 "$p" 2>/dev/null && alive=1; done
    [[ $alive == 0 ]] && break
    sleep 0.05
  done
  for p in "${pids[@]:-}"; do
    kill -KILL "$p" 2>/dev/null || true
    wait "$p" 2>/dev/null || true
  done
  rm -rf "$tmp"
}
trap cleanup EXIT

unzip -q "$HTTPS_ZIP" -d "$tmp/https"
HTTPS_ROOT="$tmp/https/oorexx_https_server_v0.4.8"
(cd "$HTTPS_ROOT" && sha256sum -c SHA256SUMS.txt >/dev/null)
(cd "$WEBDAV_ROOT" && sha256sum -c SHA256SUMS.txt >/dev/null)
mkdir -p "$HTTPS_ROOT/vendor"
ln -s "$FOREIGN_RUNTIME_ROOT" "$HTTPS_ROOT/vendor/foreign_runtime_v0.17.1"

echo '== HTTPS v0.4.8 complete suite =='
OOREXX="$OOREXX" timeout 420 bash "$HTTPS_ROOT/tests/run.sh"

echo '== WebDAV native runtime suite =='
LIBDIR="$OOREXX/lib"; [[ -d "$OOREXX/lib64" ]] && LIBDIR="$OOREXX/lib64"
export LD_LIBRARY_PATH="$FOREIGN_RUNTIME_ROOT/build:$LIBDIR${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$WEBDAV_ROOT/src:$HTTPS_ROOT/rexx:$FOREIGN_RUNTIME_ROOT/rexx:$WEBDAV_STORAGE_ROOT/src:$OOREXX/bin"
WEBDAV_REXX="$REXX" WEBDAV_STORAGE_ROOT="$WEBDAV_STORAGE_ROOT" timeout 180 bash "$WEBDAV_ROOT/tests/run_estate.sh"
# Restore HTTPS dependencies for the live fixture after the isolated native gate.
export REXX_PATH="$WEBDAV_ROOT/src:$HTTPS_ROOT/rexx:$FOREIGN_RUNTIME_ROOT/rexx:$WEBDAV_STORAGE_ROOT/src:$OOREXX/bin"

echo '== Live TLS WebDAV streaming forcing cases =='
command -v curl >/dev/null || { echo 'FAIL curl required' >&2; exit 2; }
command -v openssl >/dev/null || { echo 'FAIL openssl required' >&2; exit 2; }
mkdir -p "$tmp/stage"
openssl req -x509 -newkey rsa:2048 -nodes -addext "subjectAltName=DNS:localhost" -keyout "$tmp/server.key" -out "$tmp/server.pem" -days 1 -subj '/CN=localhost' >/dev/null 2>&1
PORT=$((24000 + RANDOM % 12000))
export HTTPS_BRIDGE_DIR="$HTTPS_ROOT/bridge"
"$REXX" "$HERE/live_webdav_streaming_server.rex" "$tmp/server.pem" "$tmp/server.key" "$PORT" "$tmp/stage" >"$tmp/server.log" 2>&1 &
server_pid=$!; pids+=("$server_pid")
for _ in $(seq 1 100); do
  grep -q 'OOREXX_HTTPS_READY' "$tmp/server.log" && break
  kill -0 "$server_pid" 2>/dev/null || { cat "$tmp/server.log" >&2; echo 'FAIL live server exited' >&2; exit 1; }
  sleep 0.1
done
grep -q 'OOREXX_HTTPS_READY' "$tmp/server.log" || { cat "$tmp/server.log" >&2; echo 'FAIL live server not ready' >&2; exit 1; }

# 16 MiB is deliberately above the fixture's 1 MiB legacy maxBodyBytes.
dd if=/dev/urandom of="$tmp/large.bin" bs=1048576 count=16 status=none
input_sha="$(sha256sum "$tmp/large.bin" | awk '{print $1}')"
curl -fsS --cacert "$tmp/server.pem" --resolve "localhost:$PORT:127.0.0.1" --http1.1 -H 'Content-Type: application/octet-stream' -H 'Expect: 100-continue' --request PUT --data-binary @"$tmp/large.bin" \
  -D "$tmp/put.headers" -o "$tmp/put.body" "https://localhost:$PORT/dav/data/large.bin"
grep -Eq '^HTTP/1.1 (201 Created|204 No Content)' "$tmp/put.headers" || { cat "$tmp/put.headers" >&2; echo 'FAIL large streaming PUT status' >&2; exit 1; }

echo 'PASS live TLS ordinary PUT exceeds legacy maxBodyBytes'
curl -fsS --cacert "$tmp/server.pem" --resolve "localhost:$PORT:127.0.0.1" --http1.1 "https://localhost:$PORT/dav/data/large.bin" -o "$tmp/get.bin"
[[ "$(sha256sum "$tmp/get.bin" | awk '{print $1}')" == "$input_sha" ]] || { echo 'FAIL streamed full GET digest mismatch' >&2; exit 1; }
echo 'PASS live TLS full GET is byte-identical'

# Each GET must get an independent StorageByteSource instance.
mkdir -p "$tmp/concurrent"
cpids=()
for n in $(seq 1 6); do
  (curl -fsS --cacert "$tmp/server.pem" --resolve "localhost:$PORT:127.0.0.1" --http1.1 "https://localhost:$PORT/dav/data/large.bin" -o "$tmp/concurrent/$n.bin") & cpids+=("$!")
done
for p in "${cpids[@]}"; do wait "$p"; done
for n in $(seq 1 6); do
  [[ "$(sha256sum "$tmp/concurrent/$n.bin" | awk '{print $1}')" == "$input_sha" ]] || { echo "FAIL concurrent GET $n digest mismatch" >&2; exit 1; }
done
echo 'PASS concurrent GETs are byte-identical'

# Successful uploads retain their backing files. Record these before the abort.
find "$tmp/stage" -type f -printf '%f\n' | sort > "$tmp/stage-before"
# Send a claimed 8 MiB PUT but disconnect after 512 KiB.  The staged session
# must abort; no namespace/catalogue publication is permitted.
set +e
{ printf 'PUT /dav/data/aborted.bin HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/octet-stream\r\nContent-Length: 8388608\r\nConnection: close\r\n\r\n'; head -c 524288 /dev/zero; } \
  | timeout 8 openssl s_client -quiet -connect "127.0.0.1:$PORT" >/dev/null 2>&1
set -e
sleep 0.3
code="$(curl -sS --cacert "$tmp/server.pem" --resolve "localhost:$PORT:127.0.0.1" --http1.1 -o /dev/null -w '%{http_code}' "https://localhost:$PORT/dav/data/aborted.bin")"
[[ "$code" == '404' ]] || { echo "FAIL aborted PUT published resource: HTTP $code" >&2; exit 1; }
find "$tmp/stage" -type f -printf '%f\n' | sort > "$tmp/stage-after"
if ! diff -u "$tmp/stage-before" "$tmp/stage-after"; then
  echo 'FAIL disconnected upload changed staging inventory' >&2
  exit 1
fi
echo 'PASS disconnected PUT leaves no published resource or orphan stage'

grep -q '^ERROR ' "$tmp/server.log" && { cat "$tmp/server.log" >&2; echo 'FAIL live qualification logged server ERROR' >&2; exit 1; }
echo 'PASS HTTPS v0.4.8 + WebDAV dev8 LIVE STREAMING QUALIFICATION'
