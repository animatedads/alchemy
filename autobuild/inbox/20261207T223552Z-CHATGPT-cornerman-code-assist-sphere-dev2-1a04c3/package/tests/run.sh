#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
rexx "$PWD/tests/test_sphere.rex"
# Running in Autobuild: exact source pins must already be in accepted package.
if [ -n "${CA_PACKAGE_ROOT:-}" ]; then
  cd "$CA_PACKAGE_ROOT"
  sha256sum -c "$OLDPWD/qualification/PACKAGE-SOURCES.sha256"
fi
