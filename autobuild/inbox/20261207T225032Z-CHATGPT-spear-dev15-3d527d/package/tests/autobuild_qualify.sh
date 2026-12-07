#!/bin/sh
# All generated libraries, fixtures and logs live outside the publish tree.
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 3 ] || { echo 'usage: autobuild_qualify.sh PHONOM_PACKAGE TOPIC_PACKAGE BOSTON_PACKAGE' >&2; exit 2; }
phonom=$(cd "$1" && pwd)
topic=$(cd "$2" && pwd)
boston=$(cd "$3" && pwd)
if [ -z "${OOREXX_INCLUDE:-}" ]; then
  for h in "$(dirname "$(command -v rexx)")/../include" /usr/local/include /usr/include /usr/include/ooRexx; do
    if [ -f "$h/oorexxapi.h" ]; then OOREXX_INCLUDE=$h; export OOREXX_INCLUDE; break; fi
  done
fi
[ -f "${OOREXX_INCLUDE:-/nonexistent}/oorexxapi.h" ] || { echo 'ooRexx C++ development headers missing' >&2; exit 2; }
# Pin the published Phonom source and Topic graph snapshot, as well as
# the model files verified by the native model wrapper's own checks.
printf '%s  %s\n' 0eba706ed937de56e64b05be34d71beb37faa61fab4db22b8c3ae66edc165e7e "$phonom/src/PhonomPredictor.cls" 35d2b4e9cd78482f7399a80037938bcda234c067901b5fba4c7bb654f02c8d3e "$phonom/src/PhonomTopicPredictor.cls" | sha256sum -c --quiet
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT HUP INT TERM
cp -R bin docs fixtures lib native tests "$root/"
cd "$root"
export LD_LIBRARY_PATH="$root/native:${LD_LIBRARY_PATH:-}"
export REXX_PATH="$phonom/src:$topic:$boston:${REXX_PATH:-}"
printf '%s  %s\n' 57e133aa1ffc7445d680cb99517e67a9db5450cd6ae961a3b21f4e7ff22d2e95 "$boston/MANIFEST.sha256" | sha256sum -c --quiet
(cd "$boston" && sha256sum -c --quiet MANIFEST.sha256)
rexx tests/selftest.rex
sh tests/run_acoustic.sh
sh tests/run_profile.sh
for build in build_lexical build_phonetic build_temporal build_phonom; do sh "native/$build.sh"; done
for test in lexical_test phonetic_test variant_test temporal_test rolling_test; do rexx "tests/$test.rex"; done
sh tests/run_hypotheses.sh
mkdir -p work/semantic
rexx tests/semantic_graph_test.rex "$topic/data" "$phonom/model-gb" "$PWD/work/semantic"
rexx tests/semantic_rolling_test.rex "$topic/data" "$phonom/model-gb" "$PWD/work/hypotheses/hypotheses.tsv"
cp -R "$boston" work/semantic/boston
rexx "$root/work/semantic/boston/compile.rex" "$root/work/semantic/boston"
rexx tests/semantic_boston_test.rex "$topic/data" "$phonom/model-gb" "$root/work/semantic/boston" "$root/work/semantic"
sh tests/run_phonom_profiles.sh "$phonom/model" "$phonom/model-gb" "$phonom/src"
sh tests/run_topic.sh "$phonom/model" "$phonom/model-gb" "$phonom/src"
sh tests/run_follower.sh "$topic" "$phonom/model" "$phonom/model-gb" "$phonom/src"
