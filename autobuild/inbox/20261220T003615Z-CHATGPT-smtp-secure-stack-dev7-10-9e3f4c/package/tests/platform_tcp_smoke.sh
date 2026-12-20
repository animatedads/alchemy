#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
cleanup() {
  if [[ -n "${pid:-}" ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
  rm -r "$WORK"
}
trap cleanup EXIT
python3 - "$WORK/port" <<'PY' &
import socket, sys
with socket.socket() as server:
    server.settimeout(15)
    server.bind(("127.0.0.1", 0))
    server.listen(1)
    with open(sys.argv[1], "w") as f:
        f.write(str(server.getsockname()[1]))
    with server.accept()[0] as peer:
        peer.settimeout(10)
        peer.sendall(b"SMTP-READY")
        data = b""
        while len(data) < 8:
            chunk = peer.recv(8 - len(data))
            if not chunk:
                break
            data += chunk
        if data != b"SMTP-ACK":
            raise SystemExit("unexpected acknowledgement")
PY
pid=$!
for _ in $(seq 1 100); do [[ -s "$WORK/port" ]] && break; sleep .05; done
[[ -s "$WORK/port" ]]
cd "$ROOT"
"${REXX_BIN:-rexx}" tests/test_platform_tcp_live.rex "$(cat "$WORK/port")"
wait "$pid"
pid=
