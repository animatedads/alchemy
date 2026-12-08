call test
say "PASS test_row_collection_project_draft"
exit 0

test:
  ws=.WireUIDesignWorkspace~new("ROW.PROJECT")
  p=.WireUIBuilderProject~new("ROW.PROJECT",ws)
  call draft p,"DESIGN.COMPONENT.DRAFT","ROW_COMPONENT",componentSpec()
  call draft p,"DESIGN.ELEMENT.DRAFT","PAX",elementSpec()
  call draft p,"DESIGN.PROJECTION.DRAFT","PAX_VIEW",projectionSpec()
  r=p~publish("ROW_SITE","1")
  call assert r~ok,"publish"
  defs=r~value["package"]~definitions
  call assert defs~items=1,"definition count"
  d=defs[1]; call assert d~hasIndex("rowContract"),"row contract compiled"
  rc=d["rowContract"]
  call assert rc["collectionSlot"]="rows" & rc["countSlot"]="rowCount","explicit collection/count"
  call assert rc["identityField"]="passengerId","identity"
  call assert rc["filterFields"][1]="familyName" & rc["sortFields"][1]="familyName","filter/sort"
  return

draft: procedure
  use arg p,verb,id,spec
  payload=.table~new; payload["artifactId"]=id; payload["spec"]=spec
  op=.WireUIDesignOperation~new("op-"p~revision"-"id,verb,p~revision,.nil,payload,"TEST","row authoring")
  r=p~applyOperation(op); call assert r~ok,"draft "id
  return
componentSpec: procedure
  s=.table~new; s["publishVersion"]="1"; s["primitive"]="ROW_COLLECTION"; return s
elementSpec: procedure
  s=.table~new; s["publishVersion"]="1"; s["semanticType"]="PASSENGER_COLLECTION"; s["fields"]=.array~of("rows","rowCount","selectedIds","workspaceContext"); s["actions"]=.array~of("PASSENGER.OPEN","PASSENGER.SELECT","PASSENGER.FILTER","PASSENGER.SORT"); return s
projectionSpec: procedure
  s=.table~new; s["publishVersion"]="1"; s["profile"]="HUMAN_VISUAL"; s["elementId"]="PAX"; s["componentId"]="ROW_COMPONENT"; s["definitionId"]="PAX_ROWS"; s["action"]="PASSENGER.OPEN"; s["bindings"]=.table~new
  rc=.table~new; rc["collectionSlot"]="rows"; rc["countSlot"]="rowCount"; rc["identityField"]="passengerId"; rc["rowFields"]=.array~of("givenName","familyName","bags"); rc["selectionMode"]="MULTI"; rc["selectedIdsSlot"]="selectedIds"; rc["workspaceContextSlot"]="workspaceContext"; rc["emptyPolicy"]="FAIL_CLOSED"; rc["filterFields"]=.array~of("familyName"); rc["sortFields"]=.array~of("familyName"); rc["rowAction"]="PASSENGER.OPEN"; rc["selectionAction"]="PASSENGER.SELECT"; rc["filterAction"]="PASSENGER.FILTER"; rc["sortAction"]="PASSENGER.SORT"; s["rowContract"]=rc; return s
assert: use arg ok,msg; if \ok then raise syntax 88.900 array("ASSERT",msg); return
::requires "WireUIBuilderAll.cls"
