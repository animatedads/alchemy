#!/bin/sh
# Restore exact stock/local-only test files from the user's own original packages.
set -eu
[ "$#" -eq 1 ] || { echo "Usage: $0 /path/to/original/package/zips"; exit 2; }
source_dir=$(realpath "$1")
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
while read -r hash file; do
 if [ -e "$file" ]; then
  actual=$(sha256sum "$file"|awk '{print $1}')
  [ "$actual" = "$hash" ] || { echo "Existing $file differs; refusing replacement"; exit 2; }
  continue
 fi
 package=${file%%/*}
 unzip -p "$source_dir/$package.zip" "$file" > "$tmp/asset"
 actual=$(sha256sum "$tmp/asset"|awk '{print $1}')
 [ "$actual" = "$hash" ] || { echo "Asset hash mismatch: $file"; exit 2; }
 mkdir -p "$(dirname "$file")"; cp "$tmp/asset" "$file"
done < LOCAL_ASSETS.sha256
sha256sum -c LOCAL_ASSETS.sha256
