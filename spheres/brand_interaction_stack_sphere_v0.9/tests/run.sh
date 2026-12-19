#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
python3 - "$ROOT" <<'PY'
import hashlib, json, pathlib, sys
root=pathlib.Path(sys.argv[1])
pack=root/'packs'/'brand-interaction-stack'
sp=json.load(open(pack/'00-sphere.json'))
assert sp['id']=='brand-interaction-stack'
assert sp['version']=='0.9'
arts={p.stem:json.load(open(p)) for p in (pack/'articles').glob('*.json')}
required={'ops.brand.start','ops.brand.current-source-state','ops.brand.estate-qualification',
'ops.brand.producer-admission','arch.brand.authority-map','arch.brand.preflattening',
'arch.brand.structured-response','arch.brand.effect-evidence','arch.brand.journey-population',
'arch.brand.governance','arch.brand.narrative-directive','ops.brand.current-compatibility',
'ops.brand.requalification','ref.brand.protocols','ref.brand.qualification'}
assert required <= set(arts)
assert all(a.get('authority')=='project-authoritative' for a in arts.values())
assert all(a.get('provenance') for a in arts.values())

start=arts['ops.brand.start']
assert start['rollup']['sha256']=='190c3e9f7b484cfccc3e0fa4fe7fe07e6f0d15838ae2024b028ccaffd9652830'

state=arts['ops.brand.current-source-state']
assert state['producer_v01']['receipt_status']=='PASS'
assert state['producer_v02_dev1']['status']=='SUPERSEDED_BEFORE_QUALIFICATION'
assert state['producer_v02_dev2']['status']=='SOURCE_CANDIDATE_NOT_ACCEPTED'
assert state['producer_v02_dev2']['test_request']=='REQ-00002161'
assert state['brand_intervention_v021']['receipt_status']=='FAIL'
assert state['brand_narrative_directive_v01_dev5']['receipt_status']=='FAIL'
assert state['brand_narrative_directive_v01_dev5']['manifest_status']=='PASS'
assert state['brand_narrative_directive_v01_dev5']['failure_stage']=='RUNTIME_VERSION_GATE'
assert state['brand_narrative_directive_v01_dev5']['brand_semantic_tests_run'] is False
assert state['brand_narrative_directive_v01_dev6']['status']=='AUTOBUILD_FAIL_RUNTIME_GATE'
assert state['brand_narrative_directive_v01_dev6']['brand_semantic_tests_run'] is False
assert state['producer_v02_dev3']['receipt_status']=='PASS'
assert state['brand_intervention_v022']['receipt_status']=='PASS'
assert state['brand_narrative_directive_v01_dev6']['estate_target']=='rexxos_grid_emulator_v0.1-dev20'
assert state['estate']['accepted_grid_status']=='PASS'
assert state['estate']['newer_grid_status']=='FAIL'
assert state['sphere_v07']['receipt_status']=='PASS'

prod=arts['ops.brand.producer-admission']
assert prod['accepted_v01']['receipt_status']=='PASS'
assert prod['accepted_v02_dev3']['receipt_status']=='PASS'

estate=arts['ops.brand.estate-qualification']
assert estate['accepted_grid']['version']=='0.1-dev20'
assert estate['accepted_grid']['status']=='PASS'
assert estate['newer_grid_candidate']['version']=='0.1-dev21'
assert estate['newer_grid_candidate']['status']=='FAIL'
assert estate['brand_dev5']['direct_brand_tests_run'] is False
assert estate['brand_dev5']['estate_grid_scenario_run'] is False

protos=arts['ref.brand.protocols']['apis']
assert protos['structured_utterance']=='structured.utterance/0.3'
assert protos['interaction_event']=='interaction.event/0.3'
assert protos['brand_interaction_effect']=='brand.interaction.effect/0.6'
assert protos['brand_journey_population']=='brand.journey.population/0.3'
assert protos['brand_intervention']=='brand.intervention/0.2'
assert protos['brand_intervention_effectiveness']=='brand.intervention.effectiveness/0.2'
assert protos['brand_intervention_governance']=='brand.intervention.governance/0.2'
assert protos['institutional_policy']=='institutional.policy/0.8'

manifest=root/'qualification'/'MANIFEST.sha256'
for line in manifest.read_text().splitlines():
    if not line.strip(): continue
    digest, rel=line.split(None,1)
    rel=rel.strip()
    assert rel!='qualification/MANIFEST.sha256'
    target=root/rel
    assert target.is_file(), rel
    assert hashlib.sha256(target.read_bytes()).hexdigest()==digest, rel
print('PASS brand-interaction-stack sphere v0.9 current-state/estate contract')
PY
