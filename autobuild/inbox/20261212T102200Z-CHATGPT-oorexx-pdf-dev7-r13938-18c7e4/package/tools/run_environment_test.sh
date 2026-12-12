#!/usr/bin/env bash
# Estate-ready PDF qualification; uses the shared Font Manager, never vendor copies.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REXX_BIN="${REXX_BIN:-rexx}"
OUTDIR="${1:-$ROOT/.qualification}"
: "${FONT_MANAGER_ROOT:=$(cd "$ROOT/.." && pwd)/oorexx_font_manager}"
if [[ ! -f "$FONT_MANAGER_ROOT/src/FontManager.cls" ]]; then
  alternate="$(cd "$ROOT/.." && pwd)/oorexx_font_manager_v0.1-dev4"
  if [[ -f "$alternate/src/FontManager.cls" ]]; then FONT_MANAGER_ROOT="$alternate"; fi
fi
[[ -f "$FONT_MANAGER_ROOT/src/FontManager.cls" ]] || {
  echo "STOP: missing shared oorexx_font_manager at $FONT_MANAGER_ROOT" >&2; exit 2;
}
mkdir -p "$OUTDIR"
export REXX_PATH="$ROOT/src:$ROOT/examples:$FONT_MANAGER_ROOT/src${REXX_PATH:+:$REXX_PATH}"

"$REXX_BIN" "$ROOT/tests/test_deflate.rex"
"$REXX_BIN" "$ROOT/tests/test_pdf_core.rex" "$OUTDIR/core.pdf"
"$REXX_BIN" "$ROOT/tests/test_flow_tables.rex" "$ROOT" "$OUTDIR/flow-tables.pdf"
"$REXX_BIN" "$ROOT/tests/test_advanced_tables.rex" "$ROOT" "$OUTDIR/advanced-tables.pdf"
"$REXX_BIN" "$ROOT/tests/test_rich_document.rex" "$ROOT" "$OUTDIR/rich-document.pdf"
(
  cd "$ROOT"
  "$REXX_BIN" tests/test_emulator_job_contract.rex
)
"$REXX_BIN" "$ROOT/tests/test_text_escaping.rex" "$OUTDIR/text-escaping.pdf"
sh "$ROOT/tests/check_text_escaping.sh" "$OUTDIR/text-escaping.pdf" "$OUTDIR/text-escaping.txt"

command -v pdfinfo >/dev/null 2>&1 || { echo 'STOP: independent pdfinfo is required' >&2; exit 2; }
pdfinfo "$OUTDIR/core.pdf" > "$OUTDIR/core.pdfinfo.txt"
pdfinfo "$OUTDIR/flow-tables.pdf" > "$OUTDIR/flow-tables.pdfinfo.txt"
pdfinfo "$OUTDIR/advanced-tables.pdf" > "$OUTDIR/advanced-tables.pdfinfo.txt"
pdfinfo "$OUTDIR/rich-document.pdf" > "$OUTDIR/rich-document.pdfinfo.txt"
pages="$(awk '/^Pages:/ {print $2}' "$OUTDIR/flow-tables.pdfinfo.txt")"
test "${pages:-0}" -ge 5
grep -q 'Page size:.*842 x 595' "$OUTDIR/advanced-tables.pdfinfo.txt"
pdftotext -layout "$OUTDIR/flow-tables.pdf" "$OUTDIR/flow-tables.txt"
grep -Fq 'Flow escape probe: Cable (5 m) \ spare' "$OUTDIR/flow-tables.txt"
grep -Fq 'Table escape probe: (blue) \ spare' "$OUTDIR/flow-tables.txt"
grep -Fq 'Uncollected TPS Reports' "$OUTDIR/flow-tables.txt"
grep -Fq 'Collected TPS Reports' "$OUTDIR/flow-tables.txt"
grep -Fq 'Overflow-content-without-a-shortcut' "$OUTDIR/flow-tables.txt"
pdftotext -layout "$OUTDIR/advanced-tables.pdf" "$OUTDIR/advanced-tables.txt"
grep -Fq 'North region' "$OUTDIR/advanced-tables.txt"
grep -Fq 'Management Notes' "$OUTDIR/advanced-tables.txt"
pdftotext -layout "$OUTDIR/rich-document.pdf" "$OUTDIR/rich-document.txt"
grep -Fq 'Executive Summary' "$OUTDIR/rich-document.txt"
grep -Fq 'TPS Inventory' "$OUTDIR/rich-document.txt"
grep -a -q '/Outlines' "$OUTDIR/rich-document.pdf"
grep -a -q '/Subtype /Link' "$OUTDIR/rich-document.pdf"
grep -a -q '/Subtype /Image' "$OUTDIR/rich-document.pdf"

# Font-related tests are optional only when external font providers are absent.
# Their absence is logged as SKIP, not represented as passing qualification.
if command -v fc-match >/dev/null 2>&1 && command -v pyftsubset >/dev/null 2>&1 && python3 -c 'import fontTools' >/dev/null 2>&1; then
  helper="$FONT_MANAGER_ROOT/tools/fonttools_service.py"
  "$REXX_BIN" "$ROOT/tests/test_managed_unicode_fonts.rex" "$ROOT $OUTDIR/managed-unicode.pdf $helper pyftsubset $OUTDIR"
  "$REXX_BIN" "$ROOT/tests/test_mixed_fallback_fonts.rex" "$ROOT $OUTDIR/mixed-fallback.pdf $helper pyftsubset $OUTDIR"
  pdftotext -layout "$OUTDIR/managed-unicode.pdf" "$OUTDIR/managed-unicode.txt"
  pdftotext -layout "$OUTDIR/mixed-fallback.pdf" "$OUTDIR/mixed-fallback.txt"
  grep -Fq 'naïve assumptions' "$OUTDIR/managed-unicode.txt"
  grep -Fq 'Καλημέρα' "$OUTDIR/managed-unicode.txt"
  grep -Fq 'Привет' "$OUTDIR/managed-unicode.txt"
  grep -Fq '日本語' "$OUTDIR/mixed-fallback.txt"
  grep -Fq 'Καλημέρα' "$OUTDIR/mixed-fallback.txt"
  grep -Fq 'Привет' "$OUTDIR/mixed-fallback.txt"
  if command -v pdffonts >/dev/null 2>&1; then
    pdffonts "$OUTDIR/managed-unicode.pdf" > "$OUTDIR/managed-unicode.pdffonts.txt"
    pdffonts "$OUTDIR/mixed-fallback.pdf" > "$OUTDIR/mixed-fallback.pdffonts.txt"
    grep -q 'CID TrueType' "$OUTDIR/managed-unicode.pdffonts.txt"
    grep -q 'CID TrueType' "$OUTDIR/mixed-fallback.pdffonts.txt"
    if grep -q 'CID Type 0C' "$OUTDIR/mixed-fallback.pdffonts.txt"; then
      echo 'STOP: unsupported CFF embedded as CID TrueType' >&2; exit 9
    fi
  else
    echo 'SKIP independent pdffonts verification (pdffonts missing)'
  fi
else
  echo 'SKIP managed-font qualification: Fontconfig or fontTools/pyftsubset unavailable'
fi

echo "PASS PDF dev7 estate qualification: $OUTDIR"
