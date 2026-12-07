/*
 * Declarative authoritative row-collection contract.
 *
 * This is authoring/runtime metadata only. It never grants authority. The
 * server still owns workspace/query/selection/result state and validates every
 * semantic action. The contract prevents renderers from guessing row identity,
 * field order, collection count, or filter/sort semantics.
 */
::class WireUIRowCollectionContract subclass AlchemyObject public
::attribute collectionSlot get
::attribute countSlot get
::attribute identityField get
::attribute rowFields get
::attribute selectionMode get
::attribute selectedIdsSlot get
::attribute workspaceContextSlot get
::attribute emptyPolicy get
::attribute filterFields get
::attribute sortFields get
::attribute rowAction get
::attribute selectionAction get
::attribute filterAction get
::attribute sortAction get
::attribute contentAddress get

::method init
  expose collectionSlot countSlot identityField rowFields selectionMode selectedIdsSlot workspaceContextSlot emptyPolicy filterFields sortFields rowAction selectionAction filterAction sortAction contentAddress
  use arg collectionSlot, identityField, rowFields=.nil, countSlot="", selectionMode="NONE", selectedIdsSlot="selectedIds", workspaceContextSlot="workspaceContext", emptyPolicy="ALLOW_EMPTY", filterFields=.nil, sortFields=.nil, rowAction="", selectionAction="", filterAction="", sortAction=""
  self~init:super(.WireUIDesignAlchemy~metadata("Declarative authoritative row collection contract"))

  collectionSlot=collectionSlot~string~strip
  countSlot=countSlot~string~strip
  identityField=identityField~string~strip
  selectionMode=selectionMode~string~strip~translate
  selectedIdsSlot=selectedIdsSlot~string~strip
  workspaceContextSlot=workspaceContextSlot~string~strip
  emptyPolicy=emptyPolicy~string~strip~translate
  rowAction=rowAction~string~strip
  selectionAction=selectionAction~string~strip
  filterAction=filterAction~string~strip
  sortAction=sortAction~string~strip

  if collectionSlot="" then raise syntax 93.906 array("row collection slot",collectionSlot)
  if identityField="" then raise syntax 93.906 array("row identity field",identityField)
  if selectionMode<>"NONE" & selectionMode<>"SINGLE" & selectionMode<>"MULTI" then raise syntax 93.914 array("selectionMode",selectionMode)
  if emptyPolicy<>"ALLOW_EMPTY" & emptyPolicy<>"FAIL_CLOSED" then raise syntax 93.914 array("emptyPolicy",emptyPolicy)
  if selectionMode<>"NONE" & selectedIdsSlot="" then raise syntax 93.906 array("selectedIdsSlot",selectedIdsSlot)

  rowFields=self~normaliseNames(rowFields,"row field")
  filterFields=self~normaliseNames(filterFields,"filter field")
  sortFields=self~normaliseNames(sortFields,"sort field")
  if rowFields~items=0 then raise syntax 93.906 array("row fields",identityField)

  contentAddress=.WireUIDesignUtil~token(self~canonicalText)
  self~registerStateVariable("collectionSlot","PUBLIC","explicit authoritative collection slot")
  self~registerStateVariable("identityField","PUBLIC","stable semantic row identity field")
  self~registerStateVariable("contentAddress","PUBLIC","deterministic row contract content address")

::method normaliseNames private
  use arg values, label
  out=.array~new; seen=.set~new
  if values==.nil then return out
  do value over values
    name=value~string~strip
    if name="" then raise syntax 93.906 array(label,name)
    if seen~hasIndex(name) then raise syntax 93.900 array(label" duplicate",name)
    seen~put(name); out~append(name)
  end
  return out

::method canonicalText
  expose collectionSlot countSlot identityField rowFields selectionMode selectedIdsSlot workspaceContextSlot emptyPolicy filterFields sortFields rowAction selectionAction filterAction sortAction
  return collectionSlot"|"countSlot"|"identityField"|".WireUIDesignUtil~canonicalArray(rowFields)"|"selectionMode"|"selectedIdsSlot"|"workspaceContextSlot"|"emptyPolicy"|".WireUIDesignUtil~canonicalArray(filterFields)"|".WireUIDesignUtil~canonicalArray(sortFields)"|"rowAction"|"selectionAction"|"filterAction"|"sortAction

::method asWire
  expose collectionSlot countSlot identityField rowFields selectionMode selectedIdsSlot workspaceContextSlot emptyPolicy filterFields sortFields rowAction selectionAction filterAction sortAction contentAddress
  d=.table~new
  d["collectionSlot"]=collectionSlot
  d["countSlot"]=countSlot
  d["identityField"]=identityField
  d["rowFields"]=.WireUIDesignUtil~copyArray(rowFields)
  d["selectionMode"]=selectionMode
  d["selectedIdsSlot"]=selectedIdsSlot
  d["workspaceContextSlot"]=workspaceContextSlot
  d["emptyPolicy"]=emptyPolicy
  d["filterFields"]=.WireUIDesignUtil~copyArray(filterFields)
  d["sortFields"]=.WireUIDesignUtil~copyArray(sortFields)
  d["rowAction"]=rowAction
  d["selectionAction"]=selectionAction
  d["filterAction"]=filterAction
  d["sortAction"]=sortAction
  d["contentAddress"]=contentAddress
  return d

::method fromWire class
  use arg d
  if d==.nil | \(d~isA(.Table) | d~isA(.Directory)) then return .nil
  return self~new(self~field(d,"collectionSlot",""),self~field(d,"identityField",""),self~field(d,"rowFields",.nil),self~field(d,"countSlot",""),self~field(d,"selectionMode","NONE"),self~field(d,"selectedIdsSlot","selectedIds"),self~field(d,"workspaceContextSlot","workspaceContext"),self~field(d,"emptyPolicy","ALLOW_EMPTY"),self~field(d,"filterFields",.nil),self~field(d,"sortFields",.nil),self~field(d,"rowAction",""),self~field(d,"selectionAction",""),self~field(d,"filterAction",""),self~field(d,"sortAction",""))

::method field class private
  use arg d,n,default
  if d~hasIndex(n) then return d[n]
  return default

::requires "WireUIDesignSupport.cls"
