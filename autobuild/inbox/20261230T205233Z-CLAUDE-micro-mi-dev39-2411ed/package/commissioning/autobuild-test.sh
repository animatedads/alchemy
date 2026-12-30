#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
cp -a . "$work/package"
cd "$work/package"
sh commissioning/prepare-binaries.sh
sh commissioning/emulator/autobuild-check.sh
# dev39: the QEMU guest from the same sources.  Its bytes depend on the compiler, so they are not compared: the image that
# runs is the one in rexxos_umi_guest_bundles.
mkdir "$work/bank"
PYTHONDONTWRITEBYTECODE=1 python3 commissioning/bank/prepare-bank-guest.py "$work/package" --scratch "$work/bank" | tail -8
