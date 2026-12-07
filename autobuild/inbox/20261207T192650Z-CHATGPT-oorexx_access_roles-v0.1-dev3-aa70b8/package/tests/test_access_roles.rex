now = .DateTime~new
past = now - .TimeSpan~new(0,0,0,0,1)
future = now + .TimeSpan~new(0,0,0,1)
scope = .ScopeCeiling~new("APP")~allow("SURFACE","*")~seal
grant = .RoleGrant~new("READ",100,"ALLOW","SURFACE","*","TENANT:{TENANT}")~seal
deny = .RoleGrant~new("DENY",100,"DENY","SURFACE","DROP","TENANT:{TENANT}")~seal
role = .RoleDefinition~new("MEMBER","1","member")~addGrant(grant)~addGrant(deny)~seal
cat = .RoleCatalogue~new("APP","1")~addRole(role)~seal
store = .RoleBindingStore~new
call check store~bind(.RoleBinding~new("B1","USER","MEMBER","TENANT:T1",past,future,"SERVICE")~seal),"binding stored"
call check store~bind(.RoleBinding~new("EXPIRED","USER","MEMBER","TENANT:T2",past,now,"SERVICE")~seal),"expired binding stored"
surface = .RoleSurface~new("OBJ1","SURFACE","READ","TENANT:T1")
drop = .RoleSurface~new("OBJ1","SURFACE","DROP","TENANT:T1")
other = .RoleSurface~new("OBJ2","SURFACE","READ","TENANT:T2")
outOfScope = .RoleSurface~new("OBJ3","USERCHANNEL","CONFIRM","TENANT:T1")
surfaces = .array~of(surface,drop,other,outOfScope)
principal = .AccessPrincipal~new("USER","key")~seal
authority = .RoleAuthority~new(cat,store,.array~of(scope))
comp = authority~compile(principal,"APP",now,surfaces)
call check comp~ok,"role compilation"
c = comp~value
call check c~policy~sealed & c~policy~defaultAction == "DENY","actual sealed default-deny policy"
call check c~policy~rules~items == 3,"only bound tenant, explicit deny retained"
do rule over c~policy~rules
  call check rule~objectPattern == "OBJ1" & rule~subjectPattern == "USER","compiled exact identities"
end
call check c~bindingsUsed~items == 1,"expired role binding omitted"
call check authority~compile(principal,"UNKNOWN",now,surfaces)~code == "DOMAIN_CEILING_REQUIRED","unknown domain denied"
call check \.RoleCanonical~matches("A","A*A"),"no overlapping wildcard impostor"
call check .RoleCanonical~matches("AB","A*B"),"wildcard expansion"
ring = .CryptoMacKeyRing~new
ring~addKey("role-proof","00112233445566778899aabbccddeeff")
sig = cat~sign(.AccessPermissionsSigner~new(ring,"role-proof"))
call check sig~verifyWith(ring),"signed catalogue evidence"
snap = store~snapshot
restored = .RoleBindingStore~new(snap)
second = .RoleAuthority~new(cat,restored,.array~of(scope))~compile(principal,"APP",now,surfaces)
call check second~ok & second~value~policyIdentity == c~policyIdentity,"RB17 detached snapshot recompile stable"
call check store~revoke("B1",now,"SERVICE"),"revoke"
call check store~epoch("USER") == 3,"authority epoch increments"
third = authority~compile(principal,"APP",now,surfaces)
call check third~ok & third~value~policy~rules~items == 0,"revoked and expired gives no authority"
call check third~value~policyIdentity \== c~policyIdentity,"policy identity changes"
restored2 = .RoleBindingStore~new(store~snapshot)
call check restored2~epoch("USER") == 3 & restored2~inForce("USER",now)~items == 0,"revocation and epochs restored"
zrole = .RoleDefinition~new("ZONED","1","zoned","GB")~addGrant(grant)~addGrant(deny)~seal
zcat = .RoleCatalogue~new("APP","2")~addRole(zrole)~seal
zstore = .RoleBindingStore~new
call check zstore~bind(.RoleBinding~new("Z1","USER","ZONED","TENANT:T1",past,future,"SERVICE","GB")~seal),"zoned binding"
zauth = .RoleAuthority~new(zcat,zstore,.array~of(scope))
un = zauth~compile(principal,"APP",now,surfaces)
call check un~ok & un~value~policy~rules~items == 1,"zoned grant cannot downgrade to unzoned compiler"
call check un~value~policy~rules[1]~action == "DENY","explicit denial survives zoning exclusion"
yes = zauth~compile(principal,"APP",now,surfaces,.FixtureZoneAdmission~new(.true))
no = zauth~compile(principal,"APP",now,surfaces,.FixtureZoneAdmission~new(.false))
call check yes~ok & yes~value~policy~rules~items == 3,"eligible role grant compiled"
call check no~ok & no~value~policy~rules~items == 1,"ineligible zone cannot reuse allow cache"
call check yes~value~policyIdentity \== no~value~policyIdentity,"zone eligibility changes effective policy"
zsnap = zstore~snapshot
call check zsnap["BINDINGS"][1]["ZONE_COUNTRIES"] == "GB","binding zone persisted"
copy = .RoleBindingStore~new(zsnap)
call check copy~inForce("USER",now)[1]~zoneCountries == "GB","binding zone restored"
call check zrole~zoneCountries == "GB","role zone retained"
call check zcat~identity \== cat~identity,"zoned catalogue identity distinct"
say "PASS test_access_roles"
exit 0
check: procedure
 use strict arg ok,label
 if \ok then raise syntax 88.900 array("FAIL "label)
 say "PASS "label
 return
::requires "AccessRoles.cls"

::class FixtureZoneAdmission
::method init
  expose eligible
  use strict arg eligible
::method allowsBinding
  expose eligible
  use strict arg binding,role
  return eligible
