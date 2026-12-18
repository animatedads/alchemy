/* Production-facing candidate: held credential is server-side, never in
   Wire detail. Gateway package must be in SessionDispatcher gateway list.
   No raw domain/game/authority is passed to a gateway instance. */
::requires 'DiplomacySecuredSurface.cls'
::requires 'SecuredAdapters.cls'
::requires 'DiplomacyWireSession.cls'

::class DiplomacySecuredSession public
::method init
  expose ingress dispatcher token
  use strict arg dispatcher,token
  ingress=.SecuredIngress~new(dispatcher,token,'wire')
  ingress~bind('DIP.READ')~bind('DIP.REFRESH')~bind('DIP.SELECT',.array~of('game'))
  ingress~bind('DIP.CREATE',.array~of('title','mode'))
  ingress~bind('DIP.SEAT',.array~of('power','kind','credential','prompt','profile'))
  ingress~bind('DIP.PROMPT',.array~of('power','prompt'))~bind('DIP.DESIGN',.array~of('power','credential'))
  ingress~bind('DIP.START')~bind('DIP.SUBMIT',.array~of('task','raw'))~seal
::method authorized
  expose ingress
  return ingress~available('DIP.READ',.table~new)
::method project
  expose ingress
  r=ingress~invoke('DIP.READ',.table~new)
  if \r~ok then return .nil
  return r~value
::method dispatch
  expose ingress
  use strict arg action,detail
  if \detail~isA(.table) & \detail~isA(.directory) then return 'BAD_DETAIL'
  /* Only the optional seat fields receive defaults. Other inputs are required
     by the sealed ingress. No user-provided principal, scope or role fields. */
  if action=='DIP.SEAT' then do
    d=detail~copy
    do key over .array~of('credential','prompt','profile')
      if \d~hasIndex(key) then d[key]=''
    end
    detail=d
  end
  r=ingress~invoke(action,detail)
  if \r~ok then return r~code
  return r~value

::class DiplomacySecuredWireSession subclass DiplomacyWireSession public
::method init
  expose checked
  use strict arg aid,sid,ap,checked
  if \checked~isA(.DiplomacySecuredSession) then raise syntax 93.900 array('Secured session required')
  if \checked~authorized then raise syntax 93.900 array('Read not authorised')
  self~init:super(aid,sid,ap,checked)
::method receive
  expose checked
  use strict arg message
  /* Transport must additionally revoke connection and outbound queue when
     identity is revoked; never return cached snapshot after failed read. */
  if \checked~authorized then return .WireUIResult~failure('AUTHENTICATION_OR_READ_REQUIRED')
  if message['type']=='UI_HELLO' | message['type']=='UI_RESYNC_REQUEST' then do
    p=checked~project
    if p==.nil then return .WireUIResult~failure('AUTHENTICATION_OR_READ_REQUIRED')
    r=self~mutateState('state',.json~toJSON(p))
    if \r~ok then return r
  end
  return self~receive:super(message)
