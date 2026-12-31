#!/bin/sh
# run_tests.sh - Brand without Cornerman: the rules of the book and of the tools (B1 to B16, B19 to B22), the example, the manifest.  Claude (Fable 5.2)
BRAND_HOME=$(cd "$(dirname "$0")" && pwd); export BRAND_HOME; cd "$BRAND_HOME" || exit 2; . bin/env.sh || exit 2; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; BAD=0
rexx tests/book.rex "$BRAND_HOME" "$T" > "$T/o" 2>&1; cat "$T/o"; grep -q '^63 of 63 passed' "$T/o" || BAD=1
rexx tools/make_manifest.rex plugin/brand > "$T/m.json" && cmp -s "$T/m.json" plugin/brand/cornerman.plugin.json && python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert len(d['tools'])==14" "$T/m.json"; if [ $? = 0 ]; then echo "   ok    B17 the manifest is what the tool makes, and it is JSON with 14 tools"; else echo "   FAILED B17 the manifest"; BAD=1; fi
rexx tools/make_manifest.rex plugin/brand surface > "$T/s"; n=0; while read -r l; do grep -qF "$l" plugin/brand/BrandSurface.cls || n=1; done < "$T/s"; if [ $n = 0 ]; then echo "   ok    B17 the surface has a method for each tool"; else echo "   FAILED B17 the surface"; BAD=1; fi
[ $BAD = 0 ] && echo "ALL PASS"; exit $BAD
