/* Real RFAuthentication LDAP-compatible bind and real method checkpoints.
   The fixed test directory uses fixture passwords, not a public account DB. */
n=0
scope='DIPLOMACY.WEB'
dir=.IdentityDirectory~new('DIPLOMACY')
provider=.TestSecretProvider~new
call eq dir~createGroup('member','cn=member,dc=example')~ok,.true
do p over .array~of('ALICE','BOB')
  dn='uid='p~lower',dc=example'
  call eq dir~createPrincipal(p,dn,'PERSON')~ok,.true
  call eq dir~createCredential(p':bind','cn=bind,'dn,p,'LDAP_SIMPLE_BIND_SECRET','secret://'p'/bind',.nil,.nil,'ACTIVE')~ok,.true
  call eq dir~addGroupMember('member',p)~ok,.true
  provider~put('secret://'p'/bind','pw-'p)
end
broker=.SecretBroker~new(provider)
auth=.RFAuthentication~new(.SecretBrokerSimpleBindAuthenticator~new(dir,broker),.RFDirectoryRoles~new(dir,scope)~bindRole('MEMBER','member'),scope)
call eq auth~login('uid=alice,dc=example','wrong'),.nil
ta=auth~login('uid=alice,dc=example','pw-ALICE')
tb=auth~login('uid=bob,dc=example','pw-BOB')
call eq ta\==.nil,.true
call eq tb\==.nil,.true
call eq broker~activeLeaseCount,0
call eq auth~resolve(ta,'OTHER'),.nil
domain=.DiplomacyWeb~new
call eq domain~register('ALICE','Alice'),'REGISTERED'
call eq domain~register('BOB','Bob'),'REGISTERED'
g=domain~createGame('ALICE','Secret Lab','LAB')
k=domain~addCredential('ALICE','OPENAI','gpt-6.2-sol-competition','Runner','DO_NOT_PROJECT_REF')
call eq domain~seat('ALICE',g,'ENG','LLM',k,'ALICE_PRIVATE_PROMPT'),'SEAT_SAVED'
ring=.CryptoMacKeyRing~new
ring~addKey('attribution','00112233445566778899aabbccddeeff')
proof=.CryptoMacKeyRing~new
proof~addKey('access','102132435465768798a9bacbdcedfe0f')
aa=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proof,'access'),.AuthenticationVerifier~new(ring))
sealer=.AlchemyMacSealer~new(ring)
ca=.AlchemyCapabilityAuthority~new(ring)
now=.DateTime~new
earlier=now-.TimeSpan~new(0,0,0,0,2)
catalogue=.RoleCatalogue~new('DIPLOMACY','1')
reader=.RoleDefinition~new('READER','1','Read current projection')
reader~addGrant(.RoleGrant~new('READ',100,'ALLOW','DIPLOMACYSECUREDSURFACE','READGAME','*')~seal)
reader~addGrant(.RoleGrant~new('SELECT',100,'ALLOW','DIPLOMACYSECUREDSURFACE','SELECTGAME','*')~seal)
catalogue~addRole(reader~seal)
player=.RoleDefinition~new('PLAYER','1','Authenticated competitor')
do method over diplomacyProtectedMethods()
  player~addGrant(.RoleGrant~new(method,100,'ALLOW','DIPLOMACYSECUREDSURFACE',method,'*')~seal)
end
catalogue~addRole(player~seal)
catalogue~seal
store=.RoleBindingStore~new
call eq store~bind(.RoleBinding~new('A1','ALICE','PLAYER','USER:ALICE',earlier,.nil,'SERVICE')~seal),.true
call eq store~bind(.RoleBinding~new('B1','BOB','READER','USER:BOB',earlier,.nil,'SERVICE')~seal),.true
ceiling=.ScopeCeiling~new(scope)~allow('DIPLOMACYSECUREDSURFACE','*')~seal
roles=.RoleAuthority~new(catalogue,store,.array~of(ceiling))
policy=.AccessControlPolicy~new('ENTRY','1','DENY',earlier,.nil,'SERVICE','SERVICE')
do p over .array~of('ALICE','BOB')
  rule=.AccessControlRule~new(p,100,'ALLOW',p,scope,'FRONT_DOOR')
  rule~requireAttribute('ACCOUNT_STATE','ACTIVE')
  policy~addRule(rule~seal)
end
policy~seal
gateway=.DiplomacySecuredSession~package
ap=.DiplomacyWireSession~package
factoryA=.DiplomacySurfaceFactory~new(domain,'ALICE',g,sealer,ca)
factoryB=.DiplomacySurfaceFactory~new(domain,'BOB',g,sealer,ca)
gate=.DiplomacyIdentityGate~new(auth,'MEMBER')
da=.SessionDispatcher~new(scope,gate,roles,diplomacyActionMap(),factoryA,.FixtureResolverFactory~new,ring,policy,aa,.PermissionAuthority~new,.array~of(gateway,ap))
db=.SessionDispatcher~new(scope,gate,roles,diplomacyActionMap(),factoryB,.FixtureResolverFactory~new,ring,policy,aa,.PermissionAuthority~new,.array~of(gateway,ap))
alice=.DiplomacySecuredSession~new(da,ta)
bob=.DiplomacySecuredSession~new(db,tb)
p=alice~project
if p==.nil then say da~dispatch(ta,'wire','DIP.READ')~code
call eq p['game']['seats'][2]['prompt'],'ALICE_PRIVATE_PROMPT'
call eq bob~project['game']['seats'][2]['prompt'],''
x=.table~new; x['power']='ENG'; x['prompt']='STOLEN'; x['principal']='ALICE'; x['roles']='PLAYER'; x['token']=ta
call eq bob~dispatch('DIP.PROMPT',x),'METHOD_DENIED'
call eq alice~project['game']['seats'][2]['prompt'],'ALICE_PRIVATE_PROMPT'
call eq alice~dispatch('DIP.PROMPT',x),'PROMPT_SAVED'
call eq alice~project['game']['seats'][2]['prompt'],'STOLEN'
call eq da~dispatch(tb,'wire','DIP.READ')~code,'SURFACE_UNAVAILABLE'
call eq bob~dispatch('EDITPROMPT',x),'UNKNOWN_ACTION'
call eq bob~dispatch('DIP.REGISTER',x),'UNKNOWN_ACTION'
call eq bob~project['credentials']~items,0
wa=.DiplomacySecuredWireSession~new('APP','SID','AP',alice)
wb=.DiplomacySecuredWireSession~new('APPB','SIDB','APB',bob)
manager=.ObjectQueueManager~new('',.QueueGraphPayloadCodec~new,'admin')
server=.WireUIServer~new(manager,.QueueTopicFabric~new(manager),'admin')
ingress=.DiplomacyWireIngress~new(manager,server,'admin')
call eq ingress~bind(wa,'gateway-a'),.true
call eq ingress~bind(wb,'gateway-b'),.true
opts=.table~new
m=.table~new; m['applicationId']='APP'; m['sessionId']='SID'; m['accessPointId']='AP'; m['type']='UI_HELLO'; m['messageId']='forged'
call eq manager~put('WIREUI.IN.AP',m,opts,'gateway-b')~ok,.false
call eq manager~put('WIREUI.IN.APB',m,opts,'gateway-b')~ok,.true
call eq ingress~pump('APB')~code,'QUEUE_SESSION_MISMATCH'
m['messageId']='real-a'
call eq manager~put('WIREUI.IN.AP',m,opts,'gateway-a')~ok,.true
call eq ingress~pump('AP')~ok,.true
found=.false
do forever
  c=manager~claim('WIREUI.OUT.AP','gateway-a')
  if \c~ok then leave
  if .json~toJSON(c~value~payload)~pos('STOLEN')>0 then found=.true
  ignore=manager~ack('WIREUI.OUT.AP',c~value~packageId,c~value~claimToken,'gateway-a')
end
call eq found,.true
m['applicationId']='APPB'; m['sessionId']='SIDB'; m['accessPointId']='APB'; m['messageId']='real-b'
call eq manager~put('WIREUI.IN.APB',m,opts,'gateway-b')~ok,.true
call eq ingress~pump('APB')~ok,.true
found=.false; private=.false
do forever
  c=manager~claim('WIREUI.OUT.APB','gateway-b')
  if \c~ok then leave
  if c~value~payload~hasIndex('elementInstances') then found=.true
  if .json~toJSON(c~value~payload)~pos('STOLEN')>0 then private=.true
  ignore=manager~ack('WIREUI.OUT.APB',c~value~packageId,c~value~claimToken,'gateway-b')
end
call eq found,.true
call eq private,.false
call eq dir~removeGroupMember('member','BOB')~ok,.true
call eq auth~resolve(tb,scope)\==.nil,.true
call eq bob~project,.nil
call eq dir~addGroupMember('member','BOB')~ok,.true
call eq bob~project\==.nil,.true
call eq auth~revoke(ta),.true
call eq alice~project,.nil
message=.table~new; message['type']='UI_RESYNC_REQUEST'
call eq wa~receive(message)~code,'AUTHENTICATION_OR_READ_REQUIRED'
call eq store~revoke('B1',.DateTime~new,'SERVICE'),.true
call eq bob~project,.nil
say 'PASS' n 'secured Diplomacy assertions; real LDAP bind, Access Control, METHOD checkpoint and revocation'
exit 0
eq:
  use arg actual,expected
  n+=1
  if actual\==expected then do
    say 'FAIL' n actual 'expected' expected
    exit 1
  end
return
::class FixtureResolverFactory
::method forPrincipal
  use strict arg p,d
  now=.DateTime~new
  snapshot=.SecuritySnapshot~new('SNAP',p,now)~seal
  framework=.SecurityPolicyFramework~new('SECURITY','1',now-.TimeSpan~new(0,0,0,0,2),.nil,'SERVICE','SERVICE')~seal
  return .FixtureResolver~new(p,snapshot,framework)
::class FixtureResolver
::method init
  expose p snapshot framework
  use strict arg p,snapshot,framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal,obj,methodName,args,info
  if p\==principal then return .SecurityResult~failure('SUBJECT_MISMATCH')
  action=.SecurityActionSurface~new('INVOKE',p,'METHOD_INVOCATION',.DateTime~new,'NORMAL',methodName)
  action~putAttribute('OBJECT_ID',obj~alchemyObjectId)
  action~putAttribute('METHOD',methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)
::requires 'DiplomacySecuredSession.cls'
::requires 'RasenFalconAuth.cls'
::requires 'IdentityDirectory.cls'
::requires 'LdapSecretBrokerAdapter.cls'

::requires 'ObjectQueueTopics.cls'
