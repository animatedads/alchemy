#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
export REXX_PATH="$root/src"
rexx -v
sh "$root/run_tests.sh"
for t in test_evidence_combiner_contract test_evidence_revision_audit test_standard_application_contract_gpt6 test_standard_application_absolute_rule_gpt6 test_standard_application_label_order_gpt6 test_standard_application_necessary_threshold_gpt6 test_image_binding_audit_gpt6 test_invalid_derivation_gpt6; do
  rexx "$root/tests/$t.rex"
done
echo 'REASONED THOUGHT v0.2-dev1 audit PASS'
