#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
pkg="$ALCHEMY_REPO_ROOT/packages/oorexx_reasoned_thought_v0.1"
export REXX_PATH="$pkg/src"
rexx -v
sh "$pkg/run_tests.sh"
for t in test_evidence_combiner_contract test_evidence_revision_audit test_standard_application_contract_gpt6 test_standard_application_absolute_rule_gpt6 test_standard_application_label_order_gpt6 test_standard_application_necessary_threshold_gpt6; do
  rexx "$pkg/tests/$t.rex"
done
rexx "$root/tests/test_image_binding_audit_gpt6.rex"

dev6="$ALCHEMY_REPO_ROOT/packages/oorexx_reasoned_thought_v0.2-dev6"
printf '%s  %s\n' '73dd9c8942342411fc6474c784653a8ec8b31234eec4255598afcbe5c12af713' "$dev6/src/WarrantLifecycle.cls" 'c4024549215fb9469a5893bbcf87359315f280f4f555b66fce1b19953ac62312' "$dev6/tests/test_warrant_lifecycle_gpt6.rex" | sha256sum -c
sh "$dev6/tests/run_warrant_lifecycle.sh"

echo 'REASONED THOUGHT SPHERE NATIVE QUALIFICATION PASS'
