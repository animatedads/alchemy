#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
sha256sum -c commissioning/witnesses.sha256
sha256sum -c commissioning/dev36-compiler-archives.sha256
sha256sum -c commissioning/emulator/native-emulator.sha256
(cd commissioning/upstream-r13938 && sha256sum -c headers.sha256)
for mode in core personality json; do
    timeout 30 "./commissioning/witnesses/native-$mode.elf" >"/tmp/umi-native-$mode-$$.log" 2>&1
    tail -6 "/tmp/umi-native-$mode-$$.log"
    grep -q 'PASS 1000 entropy boundary suites' "/tmp/umi-native-$mode-$$.log"
    if [ "$mode" = json ]; then grep -q 'Results: 284 / 284 passed, 0 failed' "/tmp/umi-native-$mode-$$.log"; fi
    rm -f "/tmp/umi-native-$mode-$$.log"
done
sh commissioning/emulator/build.sh
python3 commissioning/emulator/test_runner.py commissioning/emulator/native-emulator.elf
python3 commissioning/emulator/test_runner.py build/native-emulator.elf
