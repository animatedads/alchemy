call test
say "PASS test_row_collection_contract"
exit 0

test:
  ws=.WireUIDesignWorkspace~new("ROW.TEST")
  e=.WireUISemanticElement~new("PAX_LIST","1","PASSENGER_COLLECTION",.array~of("rows","rowCount","selectedIds","workspaceContext"),.array~of("PASSENGER.OPEN","PASSENGER.SELECT","PASSENGER.FILTER","PASSENGER.SORT"))
  c=.WireUIVisualComponent~new("ROW_LIST","1","ROW_COLLECTION")
  rc=.WireUIRowCollectionContract~new("rows","passengerId",.array~of("givenName","familyName","checkedBagCount"),"rowCount","MULTI","selectedIds","workspaceContext","FAIL_CLOSED",.array~of("familyName"),.array~of("familyName","givenName"),"PASSENGER.OPEN","PASSENGER.SELECT","PASSENGER.FILTER","PASSENGER.SORT")
  p=.WireUIProjectionDesign~new("PAX_LIST.HV","1","HUMAN_VISUAL",e~ref,c~ref,"PAX_ROWS","PASSENGER.OPEN","passenger.list","passenger.list",.nil,.nil,.nil,rc)
  call assert ws~register(e)~ok,"register element"
  call assert ws~register(c)~ok,"register component"
  call assert ws~register(p)~ok,"register projection"
  release=.WireUISiteRelease~new("ROW_CONTRACT_TEST","1")
  call assert release~pin(e~ref)~ok,"pin element"
  call assert release~pin(c~ref)~ok,"pin component"
  call assert release~pin(p~ref)~ok,"pin projection"
  call assert release~seal~ok,"seal"
  r=.WireUICompiler~new~compile(ws,release)
  call assert r~ok,"compile"
  defs=r~value~definitions
  call assert defs~items=1,"one definition"
  d=defs[1]
  call assert d~hasIndex("rowContract"),"compiled row contract present"
  w=d["rowContract"]
  call assert w["collectionSlot"]="rows","collection slot"
  call assert w["countSlot"]="rowCount","count slot separate"
  call assert w["identityField"]="passengerId","stable identity"
  call assert w["selectionMode"]="MULTI","selection mode"
  call assert w["emptyPolicy"]="FAIL_CLOSED","fail closed policy"
  call assert w["filterFields"]~items=1 & w["filterFields"][1]="familyName","filter field"
  call assert w["sortFields"]~items=2,"sort fields"
  call assert w["rowAction"]="PASSENGER.OPEN" & w["selectionAction"]="PASSENGER.SELECT","actions"
  return
assert: use arg ok,msg; if \ok then raise syntax 88.900 array("ASSERT",msg); return
::requires "WireUIBuilderAll.cls"
