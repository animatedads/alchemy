#!/bin/sh
# mkkit.sh OUT-DIR OODIALOG-WASM-DIR OODIALOG-QT6-DIR LIBOODQT -- a folder that runs on 64-bit Linux with ooRexx 5.3 and Qt 6.
# Copies the estate's parts as they are. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
set -e
OUT="$1"; WASM="$2"; QT="$3"; LIB="$4"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
P="${ALCHEMY_REPO_ROOT:?}/packages"; D="$P/oorexx_oodialog_designer_v0.77"
mkdir -p "$OUT/app" "$OUT/parts/designer" "$OUT/parts/agentbox" "$OUT/parts/slam" "$OUT/parts/logging" "$OUT/parts/oodialog" "$OUT/parts/renderer" "$OUT/licences"
cp "$HERE"/src/*.cls "$HERE"/src/*.toml "$HERE/cornerman.rex" "$OUT/app/"
cp "$D"/src/*.cls "$OUT/parts/designer/"
cp "$D"/plugins/agentbox/*.cls "$D"/plugins/agentbox/agents.txt "$D"/plugins/common/*.cls "$OUT/parts/agentbox/"
cp "$P"/oorexx_logging_v0.7/src/*.cls "$OUT/parts/logging/"
cp "$P/oorexx_slam_bostoncrab_v0.76/tests/PitfallChecker.cls" "$P/oorexx_slam_fullnelson_v0.1-dev16/FullNelson.cls" "$OUT/parts/slam/"
W="$P/oorexx_browser_v0.1-dev18/oorexx_cornerman_browser_v0.1-dev16/src"; mkdir -p "$OUT/parts/browser"; cp "$W/SearchRecord.cls" "$W/CleanText.cls" "$W/JsonText.cls" "$OUT/parts/browser/"
E="$P/oorexx_slam_controlled_english_v0.3"
cp "$E"/EnglishWords.cls "$E"/TechEnglish.cls "$E"/WordList.cls "$E"/*.src "$OUT/parts/slam/"
cp "$E/LICENSE-WordNet.txt" "$OUT/licences/"
for f in ooDialog.cls oodWeb.cls ooShapes.cls oodPrint.cls winsystm.cls oodKdeIcons.txt; do cp "$WASM/dist/$f" "$OUT/parts/oodialog/"; done
cp "$WASM/LICENSE" "$OUT/licences/CPLv1.0.txt"; cp "$WASM/NOTICE.md" "$OUT/licences/ooDialog-NOTICE.md"
cp "$QT"/src/*.cls "$LIB" "$OUT/parts/renderer/"; cp -r "$QT/native" "$OUT/parts/renderer/native"
cp "$HERE/bin/start-cornerman.sh" "$HERE/README.md" "$HERE/TEST-ME.txt" "$OUT/"
