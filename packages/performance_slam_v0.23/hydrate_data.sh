#!/bin/sh
# Architecture: Tom Dyer | Coding: ChatGPT.
set -eu
cd "$(dirname "$0")"
sha256sum -c payload/PARTS.sha256
root=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cat payload/motion-data.tar.gz.part-* > "$tmp/performance-slam-data.tar.gz"
expected=$(awk 'NR==1 {print $1}' payload/ARCHIVE.sha256)
actual=$(sha256sum "$tmp/performance-slam-data.tar.gz" | awk '{print $1}')
[ "$expected" = "$actual" ] || { echo 'Archive hash mismatch' >&2; exit 2; }
mkdir "$tmp/data"
tar -xzf "$tmp/performance-slam-data.tar.gz" -C "$tmp/data"
(cd "$tmp/data" && sha256sum -c "$root/payload/DATA.sha256")
while read -r hash file; do
 if [ -e "$file" ]; then
   actual=$(sha256sum "$file" | awk '{print $1}')
   [ "$actual" = "$hash" ] || { echo "Refusing to overwrite modified $file" >&2; exit 2; }
 fi
done < payload/DATA.sha256
while read -r hash file; do
 if [ ! -e "$file" ]; then mkdir -p "$(dirname "$file")"; cp "$tmp/data/$file" "$file"; fi
done < payload/DATA.sha256
sha256sum -c payload/DATA.sha256
echo 'Full learner and engine data hydrated.'
