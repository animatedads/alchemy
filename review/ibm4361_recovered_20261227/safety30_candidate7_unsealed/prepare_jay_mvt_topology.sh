#!/usr/bin/env bash
set -euo pipefail
ZIP=${1:-}
DEST=${2:-}
PINNED_ARCHIVE_SHA=f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d
if [[ -z "$ZIP" || -z "$DEST" || ! -f "$ZIP" ]]; then
  echo "usage: $0 TURNKEYMVTJAY1.zip DEST_DIR" >&2
  exit 2
fi
actual=$(sha256sum "$ZIP" | awk '{print $1}')
if [[ "$actual" != "$PINNED_ARCHIVE_SHA" ]]; then
  echo "error: archive SHA-256 $actual != pinned $PINNED_ARCHIVE_SHA" >&2
  exit 2
fi
mkdir -p "$DEST"
extract_one() {
  local member=$1 name=$2 expected=$3
  unzip -p "$ZIP" "$member" > "$DEST/$name"
  local got
  got=$(sha256sum "$DEST/$name" | awk '{print $1}')
  if [[ "$got" != "$expected" ]]; then
    echo "error: $member SHA-256 $got != $expected" >&2
    exit 2
  fi
  printf 'MEDIA member=%s file=%s sha256=%s\n' "$member" "$DEST/$name" "$got"
}
extract_one os360mvt/dasd/mvtres.350 mvtres.350 095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49
extract_one os360mvt/dasd/sysres.150 sysres.150 27a78b1408545b2a021e3c7f11a9ab309b3e73bec2bcbc090f4540df63656a68
extract_one os360mvt/dasd/work01.151 work01.151 92c6e32081959a9ecd3f5c76181a05caae213b8dcf1a73bb25e0f65cb9c8e4b5
extract_one os360mvt/dasd/herc01.152 herc01.152 b94f7d797920f1460e217225ef5847f99f3ce834808a6c39dbab1928a5677a24
extract_one os360mvt/dasd/spool1.153 spool1.153 d32e6589139cfa2310f2542d4ee4526ab820c8f155b8574df1951f478d292fbf
extract_one os360mvt/dasd/dlib01.351 dlib01.351 f0154182d3eddd80a343b323197a5cb70288728365a1d86c306320de2ba99a65
extract_one os360mvt/dasd/work02.352 work02.352 b10f01cec8f09e091ab09e33721966118b3590ff1dc3cdaca9bf021ea79a173b
unzip -p "$ZIP" os360mvt/mvt.cnf > "$DEST/mvt.cnf"
config_sha=$(sha256sum "$DEST/mvt.cnf" | awk '{print $1}')
[[ "$config_sha" == 741c7d19cf29ed2718d8638cf8a77b0c47d7a208a4e08c29b90b0256edb57dc1 ]] || { echo "error: mvt.cnf digest mismatch" >&2; exit 2; }
printf 'CONFIG file=%s sha256=%s\n' "$DEST/mvt.cnf" "$config_sha"
