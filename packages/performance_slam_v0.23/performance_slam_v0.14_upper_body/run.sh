#!/bin/sh
set -eu
cd "$(dirname "$0")/player"
if [ ! -f node_modules/three/package.json ]; then npm ci --omit=dev; fi
exec rexx serve.rex
