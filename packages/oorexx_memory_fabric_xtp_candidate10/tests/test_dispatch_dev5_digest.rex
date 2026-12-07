/* Diagnostic of accepted Secured Dispatch dev5 with exact shared Storage book.
 * No privilege is created, nor is the production digest rewritten. */
signal on syntax
use strict arg mode
numeric digits 30
book=.StorageZoneBook~new
book~putEndpoint(.StorageZoneEndpoint~new('NODE:UK','GB','fixture',.DateTime~new~ticks+3600))
ref=.MemoryZoneDataRef~new('F','BLOCK','B',1,'sha256:'||copies('a',64))
storage=.DiagnosticRef~new('STORAGE:fixture',copies('b',64))
book~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,'GB','fixture-memory'))
book~putPolicy(.StorageZonePolicy~new(storage~objectId,storage~digest,'GB','fixture-storage'))
adapter=.DiagnosticAuthority~new(book,storage)
requirement=.table~new
requirement[.RoleCanonical~field('FRONT','xtp')||.RoleCanonical~field('NAME','read')]=.true
gate=.AuthorizationZoneGate~new(adapter,'GB',requirement)
target=.AlchemyObject~new
call assert gate~admit(.nil,'alice','domain','xtp','read',target,'READ',.array~new)\==.nil,'bare Storage digest positive control'
call assert book~policy(ref)\==.nil & book~check(ref,.array~of('NODE:UK'))~allowed,'canonical Memory ref has live exact policy'
adapter~ref=ref
result=gate~admit(.nil,'alice','domain','xtp','read',target,'READ',.array~new)
if mode=='accepted' then call assert result==.nil,'accepted dev5 rejects canonical Memory digest (known incompatibility)'
else if mode=='proposed' then call assert result\==.nil,'proposed validation-only repair admits exact Memory digest'
else exit 2
adapter~ref=.DiagnosticRef~new(ref~objectId,ref~digest~substr(8))
call assert book~policy(adapter~ref)==.nil & gate~admit(.nil,'alice','domain','xtp','read',target,'READ',.array~new)==.nil,'stripped Memory digest is not a policy alias'
adapter~ref=.DiagnosticRef~new(ref~objectId,'sha256:'||copies('c',64))
call assert gate~admit(.nil,'alice','domain','xtp','read',target,'READ',.array~new)==.nil,'different digest denied'
adapter~ref=ref
book~suspend
call assert gate~admit(.nil,'alice','domain','xtp','read',target,'READ',.array~new)==.nil,'suspended book denied'
exit 0
syntax:
say condition('D')
say 'line' sigl
exit 1
::routine assert
use strict arg ok,label
if \ok then do
  say 'FAIL' label
  exit 1
end
say 'PASS' label

::class DiagnosticRef
::attribute objectId get
::attribute digest get
::method init
expose objectId digest
use strict arg objectId,digest
::class DiagnosticAuthority
::attribute zoneBook get
::attribute ref
::method init
expose zoneBook ref
use strict arg zoneBook,ref
::method contextFor
expose ref
use strict arg credential,principal,domain,door,action,target,method,args
now=.DateTime~new
e=.directory~new
e['VERIFIED']=.true
e['FROM']=now-.TimeSpan~new(0,0,1)
e['UNTIL']=now+.TimeSpan~new(0,10,0)
e['PRINCIPAL']=principal
e['DOMAIN']=domain
e['FRONT_DOOR']=door
e['ACTION']=action
e['OBJECT_ID']=target~alchemyObjectId:.AlchemyObject
e['METHOD']=method
e['REVISION']='fixture'
e['WORKGROUP']='fixture'
e['PROFILE']='fixture'
e['INGRESS_ENDPOINT']='NODE:UK'
e['EXECUTION_ENDPOINT']='NODE:UK'
e['FORWARD_ROUTE']=.array~of('NODE:UK')
e['REVERSE_ROUTE']=.array~of('NODE:UK')
d=.directory~new
d['REF']=ref
d['SOURCE_ENDPOINT']='NODE:UK'
d['FORWARD_ROUTE']=.array~of('NODE:UK')
d['REVERSE_ROUTE']=.array~of('NODE:UK')
e['DATA']=.array~of(d)
return e
::requires 'AuthorizationZones.cls'
::requires 'MemoryZoneDataRef.cls'
