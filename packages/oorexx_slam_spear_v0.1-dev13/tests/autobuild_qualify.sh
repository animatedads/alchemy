#!/bin/sh
# All generated libraries, fixtures and logs live outside the publish tree.
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 2 ] || { echo 'usage: autobuild_qualify.sh PHONOM_PACKAGE TOPIC_PACKAGE' >&2; exit 2; }
phonom=$(cd "$1" && pwd)
topic=$(cd "$2" && pwd)
if [ -z "${OOREXX_INCLUDE:-}" ]; then
  for h in "$(dirname "$(command -v rexx)")/../include" /usr/local/include /usr/include /usr/include/ooRexx; do
    if [ -f "$h/oorexxapi.h" ]; then OOREXX_INCLUDE=$h; export OOREXX_INCLUDE; break; fi
  done
fi
[ -f "${OOREXX_INCLUDE:-/nonexistent}/oorexxapi.h" ] || { echo 'ooRexx C++ development headers missing' >&2; exit 2; }
# Pin the published Phonom source and Topic graph snapshot, as well as
# the model files verified by the native model wrapper's own checks.
printf '%s  %s\n' 231ccfe883eca55344ed0ea5090a66b2673f4607d2da5ddaec8621506ff06aac "$phonom/src/PhonomPredictor.cls" 88c1380447525e88d3b1e8eb2015bb3b679639f57f120c357342946ebb28c166 "$phonom/src/PhonomTopicPredictor.cls" | sha256sum -c --quiet
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT HUP INT TERM
cp -R bin docs fixtures lib native tests "$root/"
cd "$root"
export LD_LIBRARY_PATH="$root/native:${LD_LIBRARY_PATH:-}"
export REXX_PATH="$phonom/src:$topic:${REXX_PATH:-}"
rexx tests/selftest.rex
sh tests/run_acoustic.sh
sh tests/run_profile.sh
for build in build_lexical build_phonetic build_temporal build_phonom; do sh "native/$build.sh"; done
for test in lexical_test phonetic_test variant_test temporal_test rolling_test; do rexx "tests/$test.rex"; done
sh tests/run_hypotheses.sh
sh tests/run_phonom_profiles.sh "$phonom/model" "$phonom/model-gb" "$phonom/src"
sh tests/run_topic.sh "$phonom/model" "$phonom/model-gb" "$phonom/src"
sh tests/run_follower.sh "$topic" "$phonom/model" "$phonom/model-gb" "$phonom/src"
