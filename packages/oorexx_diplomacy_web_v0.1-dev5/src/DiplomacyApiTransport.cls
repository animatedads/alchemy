/* Architecture: Tom Dyer. Implementation: ChatGPT.
   MI-facing provider adapter. Uses estate API Client; no shell, disk scratch,
   direct socket acquisition, automatic retry, or credential logging.
   A host-admitted port and route are mandatory. A local request ID is NOT
   a durable external side-effect/idempotency key. */
::requires 'ApiHttpTransport.cls'
::requires 'SecretBroker.cls'

::class DiplomacyApiTransport public
::method init
  expose broker reference family port route origin prefix sequence maxResponse
  use strict arg broker,reference,family,port,route,origin,prefix,maxResponse=1048576
  if \broker~isA(.SecretBroker) | reference=='' then raise syntax 93.900 array('Host Secret Broker required')
  if family\=='HAIKU' & family\=='SOL' then raise syntax 93.900 array('Provider family required')
  if port==.nil then raise syntax 93.900 array('Host API port required')
  if \port~hasMethod('EXECUTE') then raise syntax 93.900 array('API port contract')
  if \route~isA(.ApiRouteRequirement) then raise syntax 93.900 array('Host route required')
  if route~unconstrained | origin=='' | prefix=='' then raise syntax 93.900 array('Scoped egress and MI identity required')
  if \maxResponse~datatype('W') then raise syntax 93.900 array('Response bound required')
  if maxResponse<1 | maxResponse>16777216 then raise syntax 93.900 array('Response bound invalid')
  sequence=0
::method post
  expose broker reference family port route origin prefix sequence maxResponse
  use strict arg provider,body,timeout
  if provider\==family then return .array~of('ERROR',0,'')
  if \body~isA(.string) then return .array~of('ERROR',0,'')
  if body~length>1048576 then return .array~of('ERROR',0,'')
  if \timeout~datatype('W') then return .array~of('ERROR',0,'')
  if timeout<1 | timeout>600 then return .array~of('ERROR',0,'')
  lease=.nil; headers=.nil
  signal on syntax name failed
  signal on error name failed
  signal on failure name failed
  lease=broker~acquire(reference)
  if \lease~ok then signal failed
  secret=lease~secretForTrustedConsumer
  if \secret~ok then signal failed
  key=secret~value
  if key=='' | key~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-')\=0 then signal failed
  headers=.directory~new
  headers['content-type']='application/json'
  headers['accept']='application/json'
  if family=='HAIKU' then do
    endpoint='https://api.anthropic.com/v1/messages'
    headers['x-api-key']=key
    headers['anthropic-version']='2023-06-01'
  end
  else do
    endpoint='https://api.openai.com/v1/responses'
    headers['authorization']='Bearer '||key
  end
  key=''; secret=.nil
  numeric digits 18
  sequence+=1
  requestId=prefix':'sequence
  request=.ApiRequest~new(requestId,'POST',endpoint,headers,body,'INTERACTIVE',50,1000000,1000000,'',.nil,route,origin)
  response=port~execute(request,timeout,maxResponse)
  headers~empty
  lease~retire
  if \response~isA(.ApiResponse) then return .array~of('ERROR',0,'')
  if response~requestId\==requestId | response~redirectCount\=0 then return .array~of('ERROR',0,'')
  if response~errorCode\=='' then return .array~of('ERROR',0,'')
  if response~finalUrl\==endpoint then return .array~of('ERROR',0,'')
  if \response~status~datatype('W') then return .array~of('ERROR',0,'')
  if response~status<100 | response~status>599 then return .array~of('ERROR',0,'')
  if response~status\=200 then return .array~of('ERROR',response~status,'')
  if \response~body~isA(.string) then return .array~of('ERROR',0,'')
  if response~body~length>maxResponse then return .array~of('ERROR',0,'')
  return .array~of('OK',200,response~body)
failed:
  signal off syntax
  signal off error
  signal off failure
  if headers\==.nil then headers~empty
  if lease\==.nil then if lease~active then lease~retire
  return .array~of('ERROR',0,'')

/* Composition with accepted API Client v0.4.1. A deployment must supply
   its authenticated/attested SocketProvider connector, and session manager.
   Never use the default direct RxSock carrier on this path.
   read/write timeouts bound IO; they do not prove a whole-call deadline. */
::class DiplomacyMiApiPort public
::method init
  expose bridgeDirectory caFile connector sessions
  use strict arg bridgeDirectory,caFile,connector,sessions
  if bridgeDirectory=='' | caFile=='' | connector==.nil | sessions==.nil then raise syntax 93.900 array('MI API authority incomplete')
  if \connector~hasMethod('CONNECT') then raise syntax 93.900 array('MI connector required')
  if \sessions~isA(.ApiSessionManager) then raise syntax 93.900 array('MI egress sessions required')
::method execute
  expose bridgeDirectory caFile connector sessions
  use strict arg request,timeout,maxResponse
  transport=.nil
  signal on syntax name failed
  signal on error name failed
  signal on failure name failed
  cfg=.ApiHttpTransportConfig~new
  cfg~bridgeDirectory=bridgeDirectory
  cfg~caFile=caFile
  cfg~verifyPeer=.true
  cfg~followRedirects=.false
  cfg~allowCrossOriginRedirects=.false
  cfg~allowHttpsDowngrade=.false
  cfg~readTimeout=timeout
  cfg~writeTimeout=timeout
  cfg~maxBodyBytes=maxResponse
  cfg~httpVersionPolicy='HTTP1_ONLY'
  transport=.ApiHttpsTransport~new(cfg,connector)
  client=.ApiClient~new(transport,.nil,.nil,.nil,sessions)
  response=client~execute(request)
  transport~close
  return response
failed:
  signal off syntax
  signal off error
  signal off failure
  if transport\==.nil then transport~close
  return .ApiResponse~new(request~id,0,.nil,'',0,'MI_API_ERROR')
