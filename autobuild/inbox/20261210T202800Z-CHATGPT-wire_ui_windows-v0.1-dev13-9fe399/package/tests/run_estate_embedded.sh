#!/bin/sh
# Optional portable SDK smoke; requires exact ooRexx SDK and estate checkout.
set -eu
cd "$(dirname "$0")/.."
: "${OOREXX_ROOT:?set ooRexx SDK root}"
: "${ALCHEMY_REPO_ROOT:?set exact Alchemy checkout root}"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT HUP INT TERM
ln -s "$PWD/rexx" "$stage/rexx"
mkdir "$stage/dependencies"
for dep in wire_ui_server_v0.17 alchemy_objects_v0.8 oorexx_crypto_v0.8.6; do
  ln -s "$ALCHEMY_REPO_ROOT/packages/$dep" "$stage/dependencies/$dep"
done
"${CXX:-c++}" -std=c++17 -Iinclude -I"$OOREXX_ROOT/include" src/wire_windows_rexx_host.cpp tests/test_estate_embedded.cpp -L"$OOREXX_ROOT/lib" -lrexx -lrexxapi -o "$stage/test"
LD_LIBRARY_PATH="$OOREXX_ROOT/lib:${LD_LIBRARY_PATH:-}" "$stage/test" "$stage"
