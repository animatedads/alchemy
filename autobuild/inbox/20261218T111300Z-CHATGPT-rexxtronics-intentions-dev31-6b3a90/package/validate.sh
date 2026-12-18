#!/bin/sh
set -eu
grep -q 'dev31' sphere/README.md
grep -q 'qualification' sphere/README.md
grep -q '02c8313ff36f14f309d2b5d23b8076633c50d28496ea7f0f4e76ae78ffb0ebbb' sphere/README.md
printf 'Rexx-tronics sphere evidence PASS\n'
