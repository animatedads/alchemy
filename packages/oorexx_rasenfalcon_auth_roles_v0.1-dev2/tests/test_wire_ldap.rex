dir = .IdentityDirectory~new("TEST")
dn = "uid=alice,dc=example"
call check dir~createPrincipal("alice",dn,"PERSON")~ok,"directory principal"
call check dir~createCredential("alice:bind","cn=bind,"dn,"alice","LDAP_SIMPLE_BIND_SECRET","secret://alice/bind",.nil,.nil,"ACTIVE")~ok,"credential record"
call check dir~createGroup("member","cn=member,dc=example")~ok,"group"
call check dir~addGroupMember("member","alice")~ok,"member"
provider = .TestSecretProvider~new
provider~put("secret://alice/bind","fixture-password")
broker = .SecretBroker~new(provider)
verifier = .SecretBrokerSimpleBindAuthenticator~new(dir,broker)
roles = .RFDirectoryRoles~new(dir,"NOTES")~bindRole("READ","member")
auth = .RFAuthentication~new(verifier,roles,"NOTES")
call check auth~login(dn,"wrong") == .nil,"real estate bind rejects invalid credential"
token = auth~login(dn,"fixture-password")
call check token \== .nil,"real estate bind supplies attributable principal"
call check broker~activeLeaseCount == 0,"secret leases retired"
target = .Notes~new
reg = .RFMethodRegistry~new("NOTES")~register("read",target,"READ",.array~of("READ"))~register("drop",target,"DROP",.array~of("ADMIN"))~seal
app = .RFApplication~new(auth,reg)
wire = .RFWireActions~new(app,token)~bind("NOTE.READ","read",.array~of("oid"))~bind("NOTE.DROP","drop",.array~of("oid"))~seal
m = .table~new
m["detail"] = .table~new
m["detail"]["oid"] = "12345"
m["detail"]["principal"] = "admin"
m["detail"]["roles"] = "ADMIN"
m["detail"]["token"] = "attacker"
m["applicationId"] = "OTHER"
out = wire~dispatch("NOTE.READ",m)
call check out~ok,"Wire read"
call check out~value == "note:12345","Wire result value"
out = wire~dispatch("NOTE.DROP",m)
call check \out~ok & out~code == "ROLE_DEFAULT_DENY","forged Wire roles ignored"
call check target~drops == 0,"drop not executed"
call check wire~dispatch("DROP",m)~code == "ACTION_NOT_BOUND","unmapped semantic action denied"
m["detail"]["oid"] = target
call check wire~dispatch("NOTE.READ",m)~code == "INVALID_DETAIL","live object refused"
say "PASS test_wire_ldap"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
::class Notes
::attribute drops get
::method init
  expose drops
  drops = 0
::method read protected
  use strict arg oid
  return "note:"oid
::method drop protected
  expose drops
  use strict arg oid
  drops += 1
  return "drop:"oid
::requires "RasenFalconWire.cls"
::requires "IdentityDirectory.cls"
::requires "LdapSecretBrokerAdapter.cls"
