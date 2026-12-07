/* Exact Server v0.17 collection patch and event contract, not a native Win64 run. */
f=.WireWindowsEstateFixture~new(.true); bridge=f~bridge; app=f~app; view=f~view
call check f~connect,"real server collection hello"
rev=bridge~revision
call check pos("messages|VIRTUAL_LIST|workspace|",bridge~layout)>0,"native list materialisation"
call check pos("INBOX|",bridge~layout)==0,"no row HWNDs"
call check pos("WIRE_WINDOW|messages|"rev"|0|40|200000|40",bridge~stateEnvelope)>0,"initial window"
call check bridge~captureAction("messages","RangeRequested",rev,"range","8700,101")==.nil,"bounded range"
call check bridge~captureAction("messages","RangeRequested",rev,"range","8700,100,1")==.nil,"malformed range"
call check bridge~captureAction("messages","SelectionChanged",rev,"identity","37")==.nil,"ordinal not identity"
a=bridge~captureAction("messages","RangeRequested",rev,"range","8700,100")
call check a\==.nil,"canonical range event"
call check a["detail"]["start"]==8700 & a["detail"]["count"]==100 & a["renderedRevision"]==rev,"canonical numeric detail"
queued=bridge~captureAction("messages","SelectionChanged",rev,"identity","INBOX|4242|1")
r=app~receive(a); call check r~ok,"real server range"
call check bridge~accept(r~value),"atomic collection patch"
call check bridge~revision==rev+1 & view~instance("messages")["children"]~items==100,"bounded server projection"
call check pos("WIRE_WINDOW|messages|"rev+1"|8700|100|200000|100",bridge~stateEnvelope)>0,"range response"
call check bridge~captureAction("messages","SelectionChanged",rev+1,"identity","INBOX|4242|1")==.nil,"evicted identity"
r=app~receive(queued); call check \r~ok & r~code=="STALE_UI_ACTION","event time revision preserved"
rev=bridge~revision
reply=f~perform("messages","RangeRequested",rev,"range","199950,100")
call check pos("WIRE_WINDOW|messages|"rev+1"|199950|50|200000|100",reply)>0,"partial final window"
call check pos(c2x("INBOX|4242|200000"),reply)>0,"exact stable tail identity"
call check view~instance("messages")["children"]~items==50,"no whole collection"
rev=bridge~revision
f~policy~allowed=.false
reply=f~perform("messages","SelectionChanged",rev,"identity","INBOX|4242|200000")
call check reply=="WIRE_ACTION_REJECTED" & bridge~revision==rev,"server policy still owns selection"
f~policy~allowed=.true
reply=f~perform("messages","SelectionChanged",rev,"identity","INBOX|4242|200000")
call check pos("Server selected INBOX|4242|200000",reply)>0,"server selection"
rev=bridge~revision
a=bridge~captureAction("inspect","Click",rev)
call check a["detail"]["workspaceContext"]["selectedIds"][1]=="INBOX|4242|200000","server-owned workspace context"
call check bridge~accept(app~snapshot),"same revision resnapshot with ordered rows"
call check bridge~stateEnvelope==reply,"identical authoritative projection"
/* Overlap and reorder via authoritative LIST_MOVE; test exact ordered identities. */
rows=.array~new
do i=50 to 1 by -1
  row=.table~new; id="INBOX|4242|"199950+i
  row["instanceId"]=id; row["definitionKey"]="WINDOWS_ROW@1"
  row["slots"]=view~instance(id)["slots"]; rows~append(row)
end
slot=view~instance("messages")["slots"]
window=.WireUICollectionWindow~new("messages",199950,100,200000,"reverse-test","inbox",slot["windowRevision"]+1,"")
r=view~reconcileCollectionWindow("messages",rows,window)
call check r~ok & bridge~accept(r~value),"real LIST_MOVE patch"
call check pos("WIRE_ROW|messages|0|"c2x("INBOX|4242|200000"),bridge~stateEnvelope)>0,"real ordered stable identity"
call check bridge~accept(app~snapshot),"reordered server snapshot"
/* Multi-operation bad batch cannot change committed revision or leave actions open. */
rev=bridge~revision
r=view~setSlot("messages","windowLimit",101)
call check r~ok & \bridge~accept(r~value),"out of contract window fails"
call check bridge~revision==rev & bridge~blocked,"transaction rollback and fence"
call check bridge~captureAction("messages","SelectionChanged",rev,"identity","INBOX|4242|200000")==.nil,"fenced action"
out=bridge~drainOutbound
call check out~items==1 & out[1]["type"]=="UI_RESYNC_REQUEST","resync requested"
/* A newly authorised row definition may arrive after the structural delta. */
f=.WireWindowsEstateFixture~new(.true); bridge=f~bridge; app=f~app; view=f~view
call check f~connect,"cold row fixture"
def=.WireUIElementDefinition~new("WINDOWS_ROW_ALT","1","PANEL")
call check app~registerDefinition(def)~ok,"register exact row definition"
sub=.WireUISubscription~new("WINDOWS.ROWS.ALT","1","qualification")
call check sub~addDefinition(def~definitionKey),"add row definition"
app~addSubscription(sub)
call check app~activateSubscription("WINDOWS.ROWS.ALT")~ok,"authorise row definition"
call check app~refreshDefinitionManifest(.true)~ok,"refresh manifest"
do m over app~drainOutbound; call check bridge~accept(m),"new manifest"; end
rev=bridge~revision
row=.table~new; row["instanceId"]="INBOX|4242|90001"; row["definitionKey"]=def~definitionKey
s=.table~new; s["subject"]="definition delivered later"; row["slots"]=s
window=.WireUICollectionWindow~new("messages",90000,1,200000,"date-desc","inbox",2,"")
r=view~reconcileCollectionWindow("messages",.array~of(row),window)
call check r~ok & bridge~accept(r~value),"queue cold structural patch"
call check bridge~blocked & bridge~revision==rev,"cold row prevents partial commit"
call check bridge~stateEnvelope=="WIRE_ESTATE","blocked native state"
do m over bridge~drainOutbound; call check app~receive(m)~ok,"request new exact definition"; end
do m over app~drainOutbound; call check bridge~accept(m),"late exact definition"; end
call check \bridge~blocked & bridge~revision==rev+1,"cold structural replay"
call check pos(c2x("definition delivered later"),bridge~stateEnvelope)>0,"late row content"
call check bridge~accept(app~snapshot),"cold replay matches authoritative snapshot"
/* A row which cannot be represented with ABI6 must never remain visible. */
r=view~setVisible("INBOX|4242|90001",.false)
call check r~ok & \bridge~accept(r~value),"hidden row unsupported fails closed"
call check bridge~blocked,"no stale row leakage"
say "PASS real Server v0.17 200000-row bounded range, stable selection, workspace, order, tail, guard, stale, cold row def and atomic rejection"
exit 0
check:
  use strict arg ok,what
  if \ok then do; say "FAIL" what; exit 1; end
  return
::requires "WireWindowsEstateFixture.cls"
