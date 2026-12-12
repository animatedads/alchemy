#!/bin/sh
set -eu
: "${REPO_ROOT:?Alchemy repository required}"
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
p="$REPO_ROOT/packages";b="$p/oorexx_slam_bostoncrab_v0.40";t="$p/oorexx_slam_topic_follower_v0.1-dev3"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/boston/wordnet" "$tmp/spear"
for f in concepts.src lexicon.src lexicon_uk.src rules.src; do cp "$b/$f" "$tmp/boston/"; done
for f in concepts_wn.src lexicon_wn.src wn_map.words; do cp "$b/wordnet/$f" "$tmp/boston/wordnet/"; done
cp -R "$p/oorexx_slam_spear_v0.1-dev15/lib" "$p/oorexx_slam_spear_v0.1-dev15/native" "$tmp/spear/"
export REXX_PATH="$root/code:$p/performance_slam_v0.32/code:$tmp/spear:$b:$t:$p/oorexx_slam_phonom_v0.1-dev4/src:$p/structured_utterance_v0.3/src:$p/alchemy_objects_v0.8/src:$p/oorexx_crypto_v0.1/src:${REXX_PATH:-}"
rexx "$b/compile.rex" "$tmp/boston"
cd "$tmp/spear"
sh native/build.sh
sh native/build_phonom.sh
export LD_LIBRARY_PATH="$tmp/spear/native:${LD_LIBRARY_PATH:-}"
rexx "$root/tests/test_native.rex" "$tmp/boston" "$t/data"
