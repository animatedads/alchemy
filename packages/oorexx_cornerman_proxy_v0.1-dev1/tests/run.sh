#!/bin/sh
# all tests. ALCHEMY_REPO_ROOT and XTP_HOME as in env.sh; Chromium with Python's playwright for test_same_page.
set -eu
cd "$(dirname "$0")/.."; . ./env.sh; REXX="${REXX:-rexx}"
[ -f native/libtls_keytap.so ] || sh native/build.sh
T=$(mktemp -d); openssl req -x509 -newkey rsa:2048 -keyout "$T/k" -out "$T/c" -days 2 -nodes -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
python3 tests/make_transcripts.py "$T" "$T/c" "$T/k" >/dev/null; "$REXX" tests/test_tls.rex "$T"; rm -rf "$T"
"$REXX" tests/test_rules.rex
( . tests/setup.sh; python3 tests/test_wire.py ) || exit 1
( . tests/setup.sh; "$REXX" tests/test_browser.rex || { cat "$W/a.log"; exit 1; } ) || exit 1
# Chromium: skipped only when there is none to start, and then it says so. A test that fails, fails here.
if python3 tests/chromium.py --can-start >/dev/null 2>&1; then sh tests/test_same_page.sh
elif [ "${NEED_CHROMIUM:-no}" = yes ]; then echo "FAIL no Chromium here"; exit 1
else echo "SKIP test_same_page: no Chromium that Python's playwright can start"; echo "PASS oorexx_cornerman_proxy, without Chromium"; exit 0; fi
echo "PASS oorexx_cornerman_proxy"
