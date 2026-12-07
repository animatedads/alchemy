p = .PoiDemoWorkbench~new~snapshot
call check p['schema'] == 'poi.synthetic-workbench/0.3', 'schema'
call check p['scene']['protocol'] == 'WIRE-3D/0.1', 'renderer protocol'
call check p['scene']['nodes']~items == 3, 'three markers'
call check p['scene']['edges']~items == 0, 'no inferred associations'
call check p['scene']['camera']['viewMatrix']~items == 16, 'camera matrix'
do row over p['inspection']
  call check row['timeResolution'] == 'DATE_ONLY', 'civil date retained'
  call check row['evidenceRef'] == 'UNLINKED', 'no fabricated media'
  call check row['contactProven'] == .false, 'no contact'
  call check row['identityStatus'] == 'NO_IDENTITY_ASSERTED', 'no identity'
end
do node over p['scene']['nodes']
  call check node['modelMatrix']~items == 16, 'Maths model matrix'
end
ledger = .PoiEvidenceLedger~new
r = .PoiEvidenceRecord~new('r','synthetic','p','2028-12-01','DATE_ONLY','','UNREVIEWED','')
call check ledger~append(r) == 1, 'append'
call check ledger~append(r) == 0, 'duplicate rejected'
copy = ledger~records
copy~empty
call check ledger~records~items == 1, 'no mutable ledger escape'
run = .PoiMethodRun~new('r','AUTOMATED','fixture-tool','0.1','','input','output','')
call check run~provenanceComplete == .false, 'missing configuration and calibration'
obs = .PoiSceneObservation~new('obs','fictional','p','2028-12-01','DATE_ONLY','','','UNREVIEWED','SCENARIO_MARKER')
projection = .PoiSceneProjection~new
call check projection~addObservation(obs) == 1, 'scene append'
call check projection~addObservation(obs) == 0, 'scene duplicate rejected'
copy = projection~observations
copy~empty
call check projection~observations~items == 1, 'scene collection is protected'
inspector = .PoiEvidenceInspector~new
row = inspector~inspect(obs,'UNKNOWN','SCHEMATIC','DATE_ONLY','UNKNOWN','UNKNOWN','UNKNOWN')
row['identityStatus'] = 'ALTERED'
call check inspector~selected['identityStatus'] == 'UNKNOWN', 'inspection snapshot copied'
say 'PASS synthetic Workbench and model safety'
exit 0
check: procedure
  use strict arg condition, label
  if \condition then do
    say 'FAIL:' label
    exit 1
  end
  return
::requires 'PoiDemoWorkbench.cls'
::requires 'PoiEvidenceLedger.cls'

::requires 'PoiSceneProjection.cls'
::requires 'PoiEvidenceInspector.cls'
