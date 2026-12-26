#!/bin/sh
# OpenSSL digest connector 0.1: the connector test.
set -e
cd "$(dirname "$0")"
"${REXX:-rexx}" tests/test_openssl_connector.rex
