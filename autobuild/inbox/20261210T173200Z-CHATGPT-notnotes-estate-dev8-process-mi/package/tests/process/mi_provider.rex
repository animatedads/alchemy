/* MI-NOTES resident service: real ooRexx process, native Queue Fabric
 * control transport and centrally guarded NotNotes application.
 * Credentials and zoning are trusted fixtures provisioned by the harness,
 * NOT production LDAP or attested per-peer XTP keys.
 */
parse arg name,proxy,work
if name \== "MI-NOTES" then return 2
app=.MiniNotesApp~new(work||"/store")
app~seedFive
now=.DateTime~new
earlier=now - .TimeSpan~new(0,0,0,0,2)
ring=.CryptoMacKeyRing~new
ring~addKey("auth","00112233445566778899aabbccddeeff")
proof=.CryptoMacKeyRing~new
proof~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proof,"access"),.AuthenticationVerifier~new(ring))
perms=.PermissionAuthority~new
zone=.NotesTestZoneAuthority~new
config=.NotNotesEstateService~configuration(zone,"STORE:UK1","GB")
if \config~bindRole("A1","ALICE","READER","STORE:UK1",earlier,.nil,"SECURITY","GB") then return 3
gateway=.Package~new("MI-NOTES-GATEWAY",.Array~of("::class Gateway public","::method direct"," use strict arg target"," return target~readDocument('PR-1001')"))
service=.NotNotesEstateService~start(config,app,"STORE:UK1",.NotesTestIdentity~new,.NotesTestResolverFactory~new,ring,accessAuthority,perms,.Array~of(gateway))
credentials=.Table~new
credentials["MI-ALICE"]="alice"
credentials["MI-BOB"]="bob"
credentials["MI-US"]="alice"
host=.NotNotesGridServiceHost~new(proxy,name,service,credentials)
call lineout work||"/server.ready","READY"
call lineout work||"/server.ready"
say "NOTNOTES_PROCESS_RESIDENT_NATIVE_READY" name
do forever
  reply=host~poll
  if reply == .nil then do
    call SysSleep 0.02
    iterate
  end
  say "NOTNOTES_PROCESS_REPLY" reply["requestId"] reply["ok"] reply["code"]
end
return 0
::requires "NotNotesEstateService.cls"
::requires "NotNotesGridServiceHost.cls"
::requires "NotesEstateTestFixtures.cls"
::requires "MiniNotesApp.cls"
