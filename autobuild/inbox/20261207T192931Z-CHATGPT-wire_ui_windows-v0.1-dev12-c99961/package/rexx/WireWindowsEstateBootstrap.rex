/* Explicit --estate-qualification entrypoint; never a production login. */
use strict arg source,trigger,detailKey="",detailValue="",renderedRevision="0"
key="WIRE.WINDOWS.ESTATE.QUALIFICATION"
if \ .local~hasIndex(key) then do
  f=.WireWindowsEstateFixture~new(.true)
  if \f~connect then return "WIRE_ESTATE"
  .local[key]=f
end
f=.local[key]
if source=="WIRE.SYSTEM" & trigger=="Definition" then return f~bridge~layout
if source=="WIRE.SYSTEM" & trigger=="Snapshot" then do
  /* F5 asks the authoritative server for a new snapshot, not local UI state. */
  if \f~bridge~accept(f~app~snapshot) then return "WIRE_ESTATE"
  return f~bridge~stateEnvelope
end
return f~perform(source,trigger,renderedRevision,detailKey,detailValue)

::requires "WireWindowsEstateFixture.cls"
