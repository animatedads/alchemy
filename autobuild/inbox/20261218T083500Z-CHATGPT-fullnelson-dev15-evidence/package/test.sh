#!/bin/sh
set -eu
cd "$(dirname "$0")"
export REXX_PATH="$PWD${REXX_PATH:+:$REXX_PATH}"
cat src/FullNelsonCore.cls knowledge/InstitutionalKnowledge.cls | cmp - FullNelson.cls
cat grid/NelsonScanJob.adapter FullNelson.cls | cmp - grid/NelsonScanJob.cls
rexx tests/test_text.rex
rexx tests/test_segments.rex
rexx tests/test_grid_contract.rex
rexx tests/test_topology.rex
rexx tests/test_patterns.rex
rexx tests/test_markings.rex
rexx tests/test_intelligence.rex
rexx tests/test_knowledge.rex
rexx tests/test_context_scopes.rex

rexx tests/test_binding.rex
REXX_PATH="$PWD/tests/fixtures:$REXX_PATH" rexx tests/test_zone_review.rex

rexx tests/test_person_events.rex

rexx tests/test_ambiguous_shapes.rex

rexx tests/test_record_fields.rex

REXX_PATH="$PWD/tests/fixtures:$REXX_PATH" rexx tests/test_review_session.rex

sh tests/test_xtp_runner.sh
