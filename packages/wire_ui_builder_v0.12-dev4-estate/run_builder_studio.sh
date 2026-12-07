#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
SEARCH_ROOT="$(pwd)"
ROLLUP=""
SERVER_ZIP=""
SERVER_DIR=""
RUNTIME_DIR=""
OOREXX_HOME_ARG="${OOREXX_HOME:-}"
OOREXX_DEB=""
HOST_ARGS=()

usage(){ cat <<'TXT'
Wire UI Builder Studio v0.12-dev4 estate candidate launcher

Usage:
  ./run_builder_studio.sh [runtime options] [--port 8765] [--open]

Runtime options (normally auto-detected):
  --runtime-dir DIR    directory containing extracted dependency packages/zips
  --rollup ZIP         oorexxapis roll-up containing Queue Fabric/JS dependencies
  --server-root DIR    exact extracted Server edition (preferred if both editions present)
  --server-zip ZIP     wire_ui_server_v0.17.1 zip when not already extracted
  --oorexx-home DIR    ooRexx installation root (default: OOREXX_HOME or /usr/local)
  --oorexx-deb DEB     ooRexx 5.3.0 r13196 .deb; extracted privately if not installed

Host options passed through:
  --host HOST          127.0.0.1 only (unauthenticated isolated fixture)
  --port PORT          default 8765; use 0 for an ephemeral port
  --open               open the resulting URL with the desktop browser
  --json               keep startup output machine-friendly

No Python application server is used. The live runtime is:
  ooRexx -> WireUIServer v0.17.1 -> Queue Fabric dev6 -> Web Gateway v0.2 -> JS v0.4-dev6
TXT
}

while (($#)); do
  case "$1" in
    --runtime-dir) RUNTIME_DIR="$2"; shift 2;;
    --rollup) ROLLUP="$2"; shift 2;;
    --server-root) SERVER_DIR="$2"; shift 2;;
    --server-zip) SERVER_ZIP="$2"; shift 2;;
    --oorexx-home) OOREXX_HOME_ARG="$2"; shift 2;;
    --oorexx-deb) OOREXX_DEB="$2"; shift 2;;
    --host|--port) HOST_ARGS+=("$1" "$2"); shift 2;;
    --open|--json) HOST_ARGS+=("$1"); shift;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2;;
  esac
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/wire-ui-builder-v08.XXXXXX")"
cleanup(){ rm -rf "$TMP"; }
trap cleanup EXIT

candidate_roots=("$ROOT" "$(dirname "$ROOT")" "$SEARCH_ROOT")
[[ -n "$RUNTIME_DIR" ]] && candidate_roots=("$RUNTIME_DIR" "${candidate_roots[@]}")

find_dir(){
  local name="$1" base hit
  for base in "${candidate_roots[@]}"; do
    [[ -d "$base" ]] || continue
    hit="$(find "$base" -maxdepth 5 -type d -name "$name" -exec sh -c 'test -d "$1/src" && printf "%s\n" "$1"' sh {} \; 2>/dev/null | head -1 || true)"
    [[ -n "$hit" ]] && { printf '%s\n' "$hit"; return 0; }
  done
  return 1
}
find_zip(){
  local pattern="$1" base hit
  for base in "${candidate_roots[@]}"; do
    [[ -d "$base" ]] || continue
    hit="$(find "$base" -maxdepth 2 -type f -name "$pattern" -print -quit 2>/dev/null || true)"
    [[ -n "$hit" ]] && { printf '%s\n' "$hit"; return 0; }
  done
  return 1
}
extract_zip(){
  local zip="$1" name="$2"
  local dest="$TMP/$name"
  mkdir -p "$dest"; unzip -q "$zip" -d "$dest"
  local hit="$(find "$dest" -maxdepth 4 -type d -name "$name" -exec sh -c 'test -d "$1/src" && printf "%s\n" "$1"' sh {} \; | head -1)"
  [[ -n "$hit" ]] || { echo "Archive $zip does not contain $name" >&2; return 1; }
  printf '%s\n' "$hit"
}
ensure_rollup(){
  if [[ -z "$ROLLUP" ]]; then ROLLUP="$(find_zip 'oorexxapis*.zip' || true)"; fi
  [[ -n "$ROLLUP" && -f "$ROLLUP" ]] || return 1
}
resolve_pkg(){
  local name="$1" dir zip inner
  dir="$(find_dir "$name" || true)"; [[ -n "$dir" ]] && { printf '%s\n' "$dir"; return; }
  zip="$(find_zip "$name*.zip" || true)"; [[ -n "$zip" ]] && { extract_zip "$zip" "$name"; return; }
  if ensure_rollup; then
    inner="$TMP/$name.zip"
    if unzip -p "$ROLLUP" "current/$name.zip" >"$inner" 2>/dev/null && [[ -s "$inner" ]]; then extract_zip "$inner" "$name"; return; fi
  fi
  echo "Missing exact runtime package $name" >&2
  exit 3
}

if [[ -n "$SERVER_DIR" && -n "$SERVER_ZIP" ]]; then
  echo 'Specify --server-root or --server-zip, not both.' >&2; exit 2
fi
if [[ -n "$SERVER_DIR" ]]; then
  SERVER_ROOT="$(cd "$SERVER_DIR" && pwd)"
elif [[ -n "$SERVER_ZIP" ]]; then
  SERVER_ROOT="$(extract_zip "$SERVER_ZIP" wire_ui_server_v0.17.1)"
else
  # Do not let directory order choose between two same-version editions.
  mapfile -t server_dirs < <(for base in "${candidate_roots[@]}"; do
    [[ -d "$base" ]] && find "$base" -maxdepth 5 -type d -name wire_ui_server_v0.17.1 -exec realpath '{}' \;
  done | sort -u)
  if (( ${#server_dirs[@]} > 1 )); then
    echo 'Ambiguous Server 0.17.1 editions; specify --server-root or --server-zip.' >&2; exit 3
  elif (( ${#server_dirs[@]} == 1 )); then
    SERVER_ROOT="${server_dirs[0]}"
  else
    mapfile -t server_zips < <(for base in "${candidate_roots[@]}"; do
      [[ -d "$base" ]] && find "$base" -maxdepth 2 -type f -name 'wire_ui_server_v0.17.1*.zip' -exec realpath '{}' \;
    done | sort -u)
    if (( ${#server_zips[@]} != 1 )); then
      echo 'Missing or ambiguous Server archive; specify --server-zip.' >&2; exit 3
    fi
    SERVER_ROOT="$(extract_zip "${server_zips[0]}" wire_ui_server_v0.17.1)"
  fi
fi
[[ -d "$SERVER_ROOT/src" ]] || { echo 'Invalid Server source root' >&2; exit 3; }
QF_ROOT="$(resolve_pkg oorexx_queue_fabric_v0.9-dev6)"
GATEWAY_ROOT="$(resolve_pkg oorexx_queue_fabric_web_gateway_v0.2)"
JS_ROOT="$(resolve_pkg alchemy_wire_ui_js_v0.4-dev6)"
ALCHEMY_ROOT="$(resolve_pkg alchemy_objects_v0.8)"
CRYPTO_ROOT="$(resolve_pkg "${WUIB_CRYPTO_PACKAGE:-oorexx_crypto_v0.8.5}")"
verify_manifest(){
  local dir="$1"; shift
  local actual expected
  actual="$(sha256sum "$dir/MANIFEST.sha256" | cut -d' ' -f1)"
  for expected in "$@"; do
    if [[ "$actual" == "$expected" ]]; then
      (cd "$dir" && sha256sum -c MANIFEST.sha256 --status) || { echo "Manifest content mismatch: $dir" >&2; exit 3; }
      return
    fi
  done
  echo "Unqualified manifest identity: $dir ($actual)" >&2; exit 3
}
verify_manifest "$SERVER_ROOT" cae1592582b0226566bbef4e23feee66a7032ea5ed81ea7a5a5e50d257ec3cbd 338e93d425f5964737033db1242582efbea92c77408ab762fe19e063fb474c17
verify_manifest "$QF_ROOT" cd81d581888f0cb77df63370cb9a96c2d2758140fe7bb0795f43b59489174b87
verify_manifest "$GATEWAY_ROOT" 32865b38e64a525aff232ddc3db1d17809ea2665940fe9cf397a022cb5839cea
verify_manifest "$JS_ROOT" 2727d51d3eab96743c8998fb059101323a995b2e733569f3e73c3798b9d9f2fc
verify_manifest "$ALCHEMY_ROOT" 23025ab5ccc52c45999b3274e23a552c5716e5e71e36bc63db5b03927b549e0b
if [[ "${WUIB_CRYPTO_PACKAGE:-oorexx_crypto_v0.8.5}" == oorexx_crypto_v0.8.5 ]]; then
  printf '%s  %s\n' 98165b213ebe30a673451b12fd8074bd1e5f63315d8bbc24f0e24315d67dc6d0 "$CRYPTO_ROOT/src/crypto.cls" | sha256sum -c --status ||
    { echo 'Crypto 0.8.5 source identity mismatch' >&2; exit 3; }
else
  echo 'Warning: explicit legacy Crypto override; dev4 qualification does not cover it.' >&2
fi


if [[ -n "$OOREXX_HOME_ARG" && -x "$OOREXX_HOME_ARG/bin/rexx" ]]; then
  OOR="$OOREXX_HOME_ARG"
elif command -v rexx >/dev/null 2>&1; then
  REXX_BIN="$(command -v rexx)"; OOR="$(cd "$(dirname "$REXX_BIN")/.." && pwd)"
else
  [[ -n "$OOREXX_DEB" ]] || OOREXX_DEB="$(find_zip 'oorexx-5.3.0-13196*.deb' || true)"
  [[ -n "$OOREXX_DEB" && -f "$OOREXX_DEB" ]] || { echo 'ooRexx 5.3.0 r13196 not found. Install it or supply --oorexx-deb.' >&2; exit 4; }
  mkdir -p "$TMP/oorexx"; dpkg-deb -x "$OOREXX_DEB" "$TMP/oorexx"; OOR="$TMP/oorexx/usr/local"
fi
[[ -x "$OOR/bin/rexx" ]] || { echo "ooRexx executable not found under $OOR/bin" >&2; exit 4; }

export OOREXX_HOME="$OOR"
export WUIB_BUILDER_ROOT="$ROOT"
export WUIB_REXX="$OOR/bin/rexx"
export WUIB_GATEWAY_ROOT="$GATEWAY_ROOT"
export WUIB_JS_ROOT="$JS_ROOT"
export WIRE_UI_SERVER_SRC="$SERVER_ROOT/src"
export QUEUE_FABRIC_SRC="$QF_ROOT/src"
export ALCHEMY_OBJECTS_SRC="$ALCHEMY_ROOT/src"
export OOREXX_CRYPTO_SRC="$CRYPTO_ROOT/src"
export PATH="$ROOT/src:$ROOT/examples:$ROOT/integration:$SERVER_ROOT/src:$GATEWAY_ROOT/src:$QF_ROOT/src:$ALCHEMY_ROOT/src:$CRYPTO_ROOT/src:$OOR/bin:$PATH"
export REXX_PATH="$ROOT/src:$ROOT/examples:$ROOT/integration:$SERVER_ROOT/src:$GATEWAY_ROOT/src:$QF_ROOT/src:$ALCHEMY_ROOT/src:$CRYPTO_ROOT/src:$OOR/bin${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$OOR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

node "$ROOT/tools/builder-live-host.mjs" "${HOST_ARGS[@]}" &
host_pid=$!
trap 'kill -TERM "$host_pid" 2>/dev/null || true; wait "$host_pid" || true; exit 130' INT TERM
wait "$host_pid"

