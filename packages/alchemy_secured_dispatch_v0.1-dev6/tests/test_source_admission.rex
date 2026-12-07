call check .SourceAdmission~inspectSource("return target~sendWith(command,args)","GATEWAY")~items > 0,"RB06 dynamic gateway send flagged"
call check .SourceAdmission~inspectSource("interpret command","SURFACE")~items > 0,"RB06 interpreted request flagged"
call check .SourceAdmission~inspectSource("x = .CmUserChannelSurface~new","GATEWAY",.array~of("CMUSERCHANNELSURFACE"))~items > 0,"RB08 gateway surface reference flagged"
call check .SourceAdmission~inspectSource("if user~isLoggedIn then return 1","SURFACE")~items > 0,"RB12 authority branch flagged"
call check .SourceAdmission~inspectSource("use strict arg oid; return 'record:'oid","SURFACE")~items == 0,"ordinary business argument validation"
call check .SourceAdmission~inspectSource("return target~sendWith:.Object(name,args)","DISPATCH")~items == 0,"approved dispatcher zone"
call check .SourceAdmission~inspectSource("p = .PermissionPolicy~new(''APP'',''1'')","SURFACE")~items > 0,"application-built policy flagged"
call check .SourceAdmission~inspectSource("p = .AuthorizationConfiguration~new","GATEWAY")~items > 0,"gateway rule builder flagged"
call check .SourceAdmission~inspectSource("return ingress~query(action,detail)","GATEWAY")~items == 0,"central query accepted in gateway"
call check .SourceAdmission~inspectSource("return ingress~invoke(action,detail)","GATEWAY")~items == 0,"central invocation accepted in gateway"
call check .SourceAdmission~inspectSource("p = .AuthorizationConfiguration~new","TRUSTED")~items == 0,"trusted configuration zone accepted"
call check .SourceAdmission~inspectSource("book = .StorageZoneBook~new","GATEWAY")~items > 0,"gateway zone-book creation flagged"
call check .SourceAdmission~inspectSource("gate = .AuthorizationZoneGate~new","SURFACE")~items > 0,"business zone authority construction flagged"
root = filespec("location",.context~package~name)
relative = "source_fixture.txt"
manifest = .table~new
zones = .table~new
p = root || relative
size = chars(p)
s = .stream~new(p)
b = s~charIn(,size)
s~close
manifest[relative] = .RoleCanonical~hash(b)
zones[relative] = "SURFACE"
out = .SourceAdmission~verifyManifest(root,manifest,zones)
if \out~ok then say out~code out~detail
call check out~ok,"R7 nominated dependency hash verified"
manifest[relative] = copies("0",64)
call check .SourceAdmission~verifyManifest(root,manifest,zones)~code == "SOURCE_HASH_MISMATCH","modified source denied"
say "PASS test_source_admission"
exit 0
check: procedure
 use strict arg ok,label
 if \ok then raise syntax 88.900 array("FAIL "label)
 say "PASS "label
 return
::requires "SourceAdmission.cls"
