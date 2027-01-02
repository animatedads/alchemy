#!/bin/sh
# Builds the kernel, and the voice's runner if ORT_INCLUDE says where onnxruntime_c_api.h is.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -eu
cd "$(dirname "$0")"
FLAGS="-std=gnu11 -O2 -ffp-contract=off -fPIC -fvisibility=hidden -Wall -Wextra -shared"
${CC:-gcc} $FLAGS -o libmusickernel.so musickernel.c -lm
if [ -n "${ORT_INCLUDE:-}" ]; then ${CC:-gcc} $FLAGS -I "$ORT_INCLUDE" -o libmusicvoice.so musicvoice.c -ldl -lm; fi
