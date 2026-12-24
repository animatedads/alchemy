#!/bin/sh
# Invoke renamed main directly to preserve signed return values and >255 results.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/wrapper.c" <<'C'
#include <stdio.h>
int witness(void);
int main(void) { printf("%d\n", witness()); return 0; }
C
tab=$(printf '\t')
while IFS="$tab" read -r file mode expected; do
  [ "$mode" = RETURN ] || continue
  cc -std=c17 -pedantic-errors -Dmain=witness -c "shared/$file" -o "$tmp/case.o"
  cc -std=c17 "$tmp/wrapper.c" "$tmp/case.o" -o "$tmp/case"
  actual=$("$tmp/case")
  [ "$actual" = "$expected" ] || { echo "FAIL $file expected $expected got $actual"; exit 1; }
  echo "PASS $file RETURN $actual"
done < shared/manifest.tsv
