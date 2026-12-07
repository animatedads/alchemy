/* Entire test runs in trusted server, not the browser. */
dir = .IdentityDirectory~new("test-node")
call expect dir~createPrincipal("alice","uid=alice,dc=example","USER")~ok, "alice"
call expect dir~createPrincipal("bob","uid=bob,dc=example","USER")~ok, "bob"
call expect dir~createPrincipal("carol","uid=carol,dc=example","USER")~ok, "carol"
call expect dir~createGroup("viewers","cn=viewers,dc=example")~ok, "view group"
call expect dir~createGroup("editors","cn=editors,dc=example")~ok, "editor group"
call expect dir~createGroup("restricted","cn=restricted,dc=example")~ok, "restricted group"
call expect dir~addGroupMember("viewers","alice")~ok, "viewer"
call expect dir~addGroupMember("editors","bob")~ok, "editor"
call expect dir~addGroupMember("editors","carol")~ok, "editor"
call expect dir~addGroupMember("restricted","carol")~ok, "restricted"
roles = .RFDirectoryRoles~new(dir,"NOTES")
roles~bindRole("READ","viewers")~bindRole("ADMIN","editors")~bindRole("NO_DELETE","restricted")
auth = .RFAuthentication~new(.FixtureAuthenticator~new,roles,"NOTES")
alice = auth~login("alice","fixture")
bob = auth~login("bob","fixture")
carol = auth~login("carol","fixture")
call expect alice \== .nil & bob \== .nil & carol \== .nil, "valid credentials establish session"
call expect alice~length == 64 & alice \== bob, "random unique opaque sessions"
call equal .nil,auth~login("alice","wrong"),"bad credential"
call equal .nil,auth~login("bob",""),"empty credential"
call equal .nil,auth~resolve(alice,"OTHER"),"audience"
call equal .nil,auth~resolve("garbage","NOTES"),"token format"
target = .Notes~new
other = .Notes~new
registry = .RFMethodRegistry~new("NOTES")
registry~register("read",target,"WEB_READ",.array~of("READ","ADMIN"))
registry~register("drop",target,"WEB_DROP",.array~of("ADMIN"),.array~of("NO_DELETE"))
registry~alias("delete","drop")
registry~seal
app = .RFApplication~new(auth,registry)
out = app~invoke(alice,"read",.array~of("12345"))
call equal "OK",out["CODE"],"reader can read"
call equal "note:12345",out["VALUE"],"value returned"
call equal "ROLE_DEFAULT_DENY",app~invoke(alice,"drop",.array~of("12345"))["CODE"],"reader cannot drop"
call equal "ROLE_DEFAULT_DENY",app~invoke(alice,"delete",.array~of("12345"))["CODE"],"alias not privilege"
call equal "ROLE_EXPLICIT_DENY",app~invoke(carol,"drop",.array~of("12345"))["CODE"],"deny wins"
call equal "AUTHENTICATION_REQUIRED",app~invoke("","drop",.array~of("12345"))["CODE"],"anonymous"
call equal "UNKNOWN_ROUTE",app~invoke(bob,"web_drop",.array~of("12345"))["CODE"],"cannot select raw method"
call equal "UNKNOWN_ROUTE",app~invoke(bob,"SETMETHOD",.array~of("12345"))["CODE"],"cannot alter methods"
call equal "INVALID_ARGUMENTS",app~invoke(bob,"drop",.array~of(target))["CODE"],"no live object injection"
call equal 0,target~drops,"no side effects from denial"
call equal "OK",app~invoke(bob,"drop",.array~of("12345"))["CODE"],"admin drop"
call equal 1,target~drops,"body executed exactly once"
call equal "OK",app~invoke(bob,"delete",.array~of("12345"))["CODE"],"authorized alias"
call equal 2,target~drops,"alias same operation"

/* Direct message sends and attempted invocation of a different instance.
 * They use the same Security Manager, but bypass the route table entirely.
 */
p = .RFRolePolicy~new(auth,registry,alice)
r = .Routine~new("direct",.array~of("use strict arg target","return target~web_drop('12345')"))
r~setSecurityManager(.AlchemySecurityManager~new(p))
call denied r,target,"direct protected send"
call equal "ROLE_DEFAULT_DENY",p~decisionCode,"direct method denied"
p = .RFRolePolicy~new(auth,registry,bob)
r = .Routine~new("direct",.array~of("use strict arg target","return target~web_drop('12345')"))
r~setSecurityManager(.AlchemySecurityManager~new(p))
call denied r,other,"different object"
call equal "METHOD_NOT_REGISTERED",p~decisionCode,"identity bound"
call equal 0,other~drops,"other object no body"
p = .RFRolePolicy~new(auth,registry,bob)
r = .Routine~new("direct",.array~of("use strict arg target","return target~not_registered('12345')"))
r~setSecurityManager(.AlchemySecurityManager~new(p))
call denied r,target,"new protected method has no default grant"
call equal "METHOD_NOT_REGISTERED",p~decisionCode,"unlisted method"
call equal 2,target~drops,"unlisted body not run"

/* Credentials, role changes and suspension are evaluated anew. */
call expect dir~removeGroupMember("editors","bob")~ok,"remove role"
call equal "ROLE_DEFAULT_DENY",app~invoke(bob,"drop",.array~of("12345"))["CODE"],"no stale role cache"
call expect dir~addGroupMember("editors","bob")~ok,"restore role"
call expect dir~setEntityState("bob","SUSPENDED")~ok,"suspend"
call equal "AUTHENTICATION_REQUIRED",app~invoke(bob,"drop",.array~of("12345"))["CODE"],"suspended account"
call expect dir~setEntityState("bob","ACTIVE")~ok,"reactivate"
call equal "AUTHENTICATION_REQUIRED",app~invoke(bob,"drop",.array~of("12345"))["CODE"],"suspension invalidated session"
bob = auth~login("bob","fixture")
call expect bob \== .nil,"fresh login"
call expect dir~setEntityState("editors","INACTIVE")~ok,"disable group"
call equal "ROLE_DEFAULT_DENY",app~invoke(bob,"drop",.array~of("12345"))["CODE"],"inactive role group"
call expect dir~setEntityState("editors","ACTIVE")~ok,"restore group"
app2 = .RFApplication~new(auth,registry,.RestrictAll~new)
call equal "ADDITIONAL_POLICY_DENIED",app2~invoke(bob,"drop",.array~of("12345"))["CODE"],"additional policy veto"
call equal 2,target~drops,"veto body not executed"
call expect auth~revoke(bob),"revoke session"
call equal "AUTHENTICATION_REQUIRED",app~invoke(bob,"drop",.array~of("12345"))["CODE"],"revocation"
call equal 2,target~drops,"no denied side effects"
call equal "AUTHENTICATION_REQUIRED",.RFApplication~new(auth,.RFMethodRegistry~new("ELSE")~register("drop",target,"WEB_DROP",.array~of("ADMIN"))~seal)~invoke(alice,"drop",.array~of("12345"))["CODE"],"cross-application replay"
call expect app~auditEvents~items > 0,"audit exists"
events = app~auditEvents
event = events[1]
event["DECISION"] = "tampered"
call equal "ALLOW",app~auditEvents[1]["DECISION"],"audit is detached"

/* Registry admission and drift attacks. */
call rejectedRegister target
mutated = .Notes~new
rr = .RFMethodRegistry~new("NOTES")~register("drop",mutated,"WEB_DROP",.array~of("ADMIN"))~seal
dd = .RFApplication~new(auth,rr)
bob = auth~login("bob","fixture")
mutated~testReplace("WEB_DROP",.Method~new("WEB_DROP",.array~of("return 'bypass'")))
call equal "METHOD_DRIFT",dd~invoke(bob,"drop",.array~of("12345"))["CODE"],"unprotected method overlay rejected"
shortAuth = .RFAuthentication~new(.FixtureAuthenticator~new,roles,"NOTES",1)
shortToken = shortAuth~login("alice","fixture")
call expect shortToken \== .nil,"short-lived token"
call SysSleep 2
call equal .nil,shortAuth~resolve(shortToken,"NOTES"),"expired token"
call expect auth~revokePrincipal("alice") > 0,"principal-wide lockout"
call equal "AUTHENTICATION_REQUIRED",app~invoke(alice,"read",.array~of("12345"))["CODE"],"all principal sessions revoked"

say "PASS test_roles"
exit 0
expect: procedure
  use strict arg condition, label
  if \condition then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
equal: procedure
  use strict arg expected,actual,label
  if expected \== actual then raise syntax 88.900 array("FAIL "label" expected="expected" actual="actual)
  say "PASS "label
  return
denied: procedure
  use strict arg routine,obj,label
  signal on syntax name caught
  result = routine~call(obj)
  signal off syntax
  raise syntax 88.900 array("FAIL no denial: "label)
caught:
  say "PASS "label
  return

rejectedRegister: procedure
  use strict arg target
  signal on syntax name registerCaught
  rr = .RFMethodRegistry~new("NOTES")
  rr~register("unsafe",target,"UNPROTECTED",.array~of("ADMIN"))
  signal off syntax
  raise syntax 88.900 array("FAIL unprotected registered")
registerCaught:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  say "PASS unprotected method refused at registration"
  return

::class FixtureAuthenticator
::method bind
  use strict arg name,credential
  if credential \== "fixture" then return .FixtureBind~new(.false,"")
  if wordpos(name,"alice bob carol") == 0 then return .FixtureBind~new(.false,"")
  return .FixtureBind~new(.true,name)
::class FixtureBind
::attribute ok get
::attribute principalId get
::method init
  expose ok principalId
  use strict arg ok,principalId

::class Notes
::attribute drops get
::method init
  expose drops
  drops = 0
::method web_read protected
  use strict arg oid
  return "note:"oid
::method web_drop protected
  expose drops
  use strict arg oid
  drops += 1
  return "dropped:"oid
::method not_registered protected
  expose drops
  use strict arg oid
  drops += 100
  return "bad"
::method testReplace
  use strict arg name,m
  self~setMethod(name,m)
::method unprotected
  return "unsafe"
::class RestrictAll
::method evaluateFor
  use strict arg principal,scope,checkpoint,info
  return .AlchemySecurityDecision~new(.false,"Denied")

::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
