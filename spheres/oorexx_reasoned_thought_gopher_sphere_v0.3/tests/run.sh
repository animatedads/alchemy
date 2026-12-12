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
echo 'REASONED THOUGHT SPHERE NATIVE QUALIFICATION PASS'
