#!/bin/sh
# Builds the kernel beside its source.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -eu
cd "$(dirname "$0")"
${CC:-gcc} -std=gnu11 -O2 -ffp-contract=off -fPIC -fvisibility=hidden -Wall -Wextra -shared -o libmusickernel.so musickernel.c -lm
