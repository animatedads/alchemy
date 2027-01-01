#!/bin/sh
# builds libtls_keytap.so beside this file, or in the folder given. Needs cc and the OpenSSL 3 headers.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
"${CC:-cc}" ${CFLAGS:--O2 -fPIC -Wall -Wextra -Werror} -shared -o "${1:-$here}/libtls_keytap.so" "$here/tls_keytap.c" -lssl -lcrypto -lpthread
