#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
destination="${1:?trusted native output directory required}"
mkdir -p "$destination"
"${CC:-cc}" -std=c11 -D_DEFAULT_SOURCE -O2 -Wall -Wextra -Werror -fPIC -shared \
  -Wl,-z,relro,-z,now -o "$destination/libsmtp_mx_resolver.so" "$root/smtp_mx_resolver.c" -lresolv
