#!/bin/sh
set -eu
grep -q 'dev31' sphere/README.md
grep -q '20261218T111200Z-CHATGPT-rexxtronics-dev31-8e41c2' sphere/README.md
grep -q 'dev32' sphere/README.md
printf 'Rexx-tronics sphere evidence PASS\n'
