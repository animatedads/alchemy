#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
cp -a . "$work/package"
cd "$work/package"
sh commissioning/prepare-binaries.sh
sh commissioning/emulator/autobuild-check.sh
