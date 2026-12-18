/* Trusted application surface. The estate dispatcher gates each actual
   PROTECTED method; the immutable session underneath applies game ownership,
   seat and correspondence ACLs. No dynamic client method/routine execution. */
::requires 'DiplomacySession.cls'
::requires 'SecuredDispatch.cls'
::requires 'AlchemyObject.cls'

::class DiplomacySecuredSurface subclass AlchemyObject public
::method init
  expose session
  use strict arg sealer,capAuthority,session
  metadata=.directory~new
  metadata['PURPOSE']='Diplomacy authenticated session'; metadata['PACKAGE_VERSION']='0.1-dev3'
  metadata['AUTHORSHIP']=.array~of('CHATGPT'); metadata['STANDARDS']=.array~of('METHOD-PERMISSION'); metadata['DESIGN_LIMITATIONS']=.array~of('Host owns identity and application scope')
  self~init:super(metadata,sealer,capAuthority)
::method readGame protected
  expose session
  return session~project
::method refreshGame protected
  expose session
  return session~dispatch('DIP.REFRESH',.table~new)
::method selectGame protected
  expose session
  use strict arg game
  x=.table~new; x['game']=game
  return session~dispatch('DIP.SELECT',x)
::method createGame protected
  expose session
  use strict arg title,mode
  x=.table~new; x['title']=title; x['mode']=mode
  return session~dispatch('DIP.CREATE',x)
::method seatGame protected
  expose session
  use strict arg power,kind,credential,prompt,profile
  x=.table~new; x['power']=power; x['kind']=kind; x['credential']=credential; x['prompt']=prompt; x['profile']=profile
  return session~dispatch('DIP.SEAT',x)
::method editPrompt protected
  expose session
  use strict arg power,prompt
  x=.table~new; x['power']=power; x['prompt']=prompt
  return session~dispatch('DIP.PROMPT',x)
::method designPrompt protected
  expose session
  use strict arg power,credential
  x=.table~new; x['power']=power; x['credential']=credential
  return session~dispatch('DIP.DESIGN',x)
::method startGame protected
  expose session
  return session~dispatch('DIP.START',.table~new)
::method submitTask protected
  expose session
  use strict arg task,raw
  x=.table~new; x['task']=task; x['raw']=raw
  return session~dispatch('DIP.SUBMIT',x)

/* Each connection gets a registry tied to its verified principal and exact
   session, not a lookup by client-selected identity or game. Host constructs
   only after verified authentication; per-game ACLs are still evaluated. */
::class DiplomacySurfaceFactory public
::method init
  expose principal registry
  use strict arg domain,principal,selected,sealer,capAuthority
  surface=.DiplomacySecuredSurface~new(sealer,capAuthority,.DiplomacySession~new(domain,principal,selected))
  registry=.SecuredSurfaceRegistry~new~admit('GAME',surface,'USER:'principal,diplomacyProtectedMethods())~seal
::method forPrincipal
  expose principal registry
  use strict arg verified,scope
  if scope\=='DIPLOMACY.WEB' | verified\==principal then return .nil
  return registry

::routine diplomacyProtectedMethods public
  return .array~of('READGAME','REFRESHGAME','SELECTGAME','CREATEGAME','SEATGAME','EDITPROMPT','DESIGNPROMPT','STARTGAME','SUBMITTASK')
::routine diplomacyActionMap public
  m=.ActionMap~new
  m~add('wire','DIP.READ','GAME','READGAME')
  m~add('wire','DIP.REFRESH','GAME','REFRESHGAME')
  m~add('wire','DIP.SELECT','GAME','SELECTGAME')
  m~add('wire','DIP.CREATE','GAME','CREATEGAME')
  m~add('wire','DIP.SEAT','GAME','SEATGAME')
  m~add('wire','DIP.PROMPT','GAME','EDITPROMPT')
  m~add('wire','DIP.DESIGN','GAME','DESIGNPROMPT')
  m~add('wire','DIP.START','GAME','STARTGAME')
  m~add('wire','DIP.SUBMIT','GAME','SUBMITTASK')
  return m~seal

/* Binding store permissions and live directory membership are both required.
   A session-specific role is configured by the host, not chosen by a browser.
   If its directory group is removed, even a stale RoleBindingStore grant
   cannot admit the connection. Change role by issuing a new host session. */
::class DiplomacyIdentityGate public
::method init
  expose auth requiredRole
  use strict arg auth,requiredRole
  if auth==.nil | requiredRole=='' then raise syntax 93.900 array('Directory role required')
  requiredRole=requiredRole~upper
::method resolve
  expose auth requiredRole
  use strict arg credential,scope
  if scope\=='DIPLOMACY.WEB' then return .nil
  record=auth~resolve(credential,scope)
  if record==.nil then return .nil
  if record['APPLICATION']\==scope then return .nil
  if \record['ROLES']~isA(.directory) then return .nil
  if record['ROLES'][requiredRole]\==.true then return .nil
  return record
