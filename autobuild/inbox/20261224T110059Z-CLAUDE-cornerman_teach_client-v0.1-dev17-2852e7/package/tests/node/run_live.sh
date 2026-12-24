#!/bin/sh
# The sign-in and the bridge against a real Cornerman core dev34 over TLS on 127.0.0.1 (BR10).
# With the folder of the rules plugin as an argument that plugin is installed in the node; without, the bridge is
# expected to say that the tool is not there. Needs rexx, java, openssl, and ALCHEMY_REPO_ROOT or a place in the repository.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 December 2026.    sh tests/node/run_live.sh [RULESPKG]
set -eu
node=$(cd "$(dirname "$0")" && pwd); root=$(cd "$node/../.." && pwd)
for t in rexx java javac openssl python3; do command -v $t >/dev/null || { echo "FAIL environment: $t not found"; exit 1; }; done
rules="${1:-none}"; mode=RULES; [ "$rules" = none ] && mode=NORULES
W=$(mktemp -d); port=$(python3 -I -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')
trap 'touch "$W/n/stop"; sleep 1; kill "$(cat "$W/n/pid" 2>/dev/null)" 2>/dev/null || true; rm -rf "$W"' EXIT
[ -d "$root/build/test-classes" ] || { echo "FAIL run scripts/run_tests.sh first: it builds the classes"; exit 1; }
sh "$node/start_node.sh" "$W/n" "$rules" "$port" "$mode"
java -Djava.awt.headless=true -cp "$root/build/classes:$root/build/test-classes" org.rasenfalcon.cornerman.teach.BridgeTests live "$W/n" "$port" "$mode"
