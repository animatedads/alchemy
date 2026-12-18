/* Native Rasen Falcon remote MCP transport through owned ooRexx API Client.
   Inject only an ApiClient configured with approved TLS/CA/identity and a
   verified operator principal from the owning authentication service.
   The UI never sees credentials, chooses a recipient, or sets mcp.principal. */
::class RFRemoteMcpTransport public
::attribute principal get

::method init
  expose api endpoint principal sequence route
  use strict arg apiArg,endpointArg,identityProvider,routeArg=.nil
  if apiArg==.nil | \apiArg~hasMethod('EXECUTE') then raise syntax 88.900 array('Native ApiClient required')
  if identityProvider==.nil then raise syntax 88.900 array('Verified operator identity provider required')
  if \identityProvider~hasMethod('VERIFIED') | \identityProvider~hasMethod('PRINCIPAL') then raise syntax 88.900 array('Invalid identity provider')
  if identityProvider~verified<>.true then raise syntax 88.900 array('Operator identity not verified')
  principal=identityProvider~principal~string~strip
  if principal='' | principal~upper='CHATGPT' | principal~upper='ANONYMOUS' then raise syntax 88.900 array('Human operator principal required')
  endpoint=endpointArg~string~strip
  if endpoint~lower~left(8)<>'https://' then raise syntax 88.900 array('MCP endpoint must be HTTPS')
  if endpoint~pos('@')>0 | endpoint~pos('#')>0 then raise syntax 88.900 array('MCP endpoint authority invalid')
  api=apiArg;route=routeArg;sequence=0

::method requestsList
  use arg unreadOnly=.false
  args=.directory~new;args['unreadOnly']=unreadOnly
  r=self~invoke('project.requests.list',args)
  if \r~ok then return r
  if r~value==.nil then return .RFOperatorResult~failure('MCP_LIST_EMPTY')
  if \r~value~hasIndex('requests') then return .RFOperatorResult~failure('MCP_LIST_MALFORMED')
  if \r~value['requests']~isA(.Array) then return .RFOperatorResult~failure('MCP_LIST_NOT_ARRAY')
  return .RFOperatorResult~success(r~value['requests'],'REQUESTS_LISTED')

::method markRead
  use strict arg requestId
  args=.directory~new;args['requestId']=requestId
  return self~invoke('project.request.mark_read',args)

::method requestReply
  use strict arg requestId,body,requestType
  args=.directory~new
  args['requestId']=requestId;args['body']=body;args['requestType']=requestType
  return self~invoke('project.request.reply',args)

::method invoke
  expose api endpoint sequence route
  use strict arg toolName,arguments
  if toolName<>'project.requests.list' & toolName<>'project.request.reply' & toolName<>'project.request.mark_read' & toolName<>'project.components.list' & toolName<>'sphere.check' then return .RFOperatorResult~failure('MCP_TOOL_NOT_ALLOWED')
  sequence+=1
  id=sequence
  meta=.directory~new
  meta['io.modelcontextprotocol/protocolVersion']='2026-07-28'
  params=.directory~new;params['_meta']=meta;params['name']=toolName;params['arguments']=arguments
  rpc=.directory~new;rpc['jsonrpc']='2.0';rpc['id']=id;rpc['method']='tools/call';rpc['params']=params
  headers=.directory~new
  headers['content-type']='application/json'
  headers['accept']='application/json'
  headers['mcp-protocol-version']='2026-07-28'
  headers['mcp-method']='tools/call'
  headers['mcp-name']=toolName
  request=.ApiRequest~new('rfop-'||id,'POST',endpoint,headers,.json~toJSON(rpc), -
      'API_CONTROL',50,1000000,1000000,'',.directory~new,route,'')
  signal on syntax name transportError
  response=api~execute(request)
  signal off syntax
  if response==.nil then return .RFOperatorResult~failure('MCP_NO_RESPONSE_UNKNOWN_OUTCOME')
  if \response~ok then return .RFOperatorResult~failure('MCP_HTTP_'||response~status||'_UNKNOWN_OUTCOME')
  signal on syntax name malformedResponse
  packet=.json~fromJSON(response~body)
  if packet==.nil | \packet~isA(.Directory) then return .RFOperatorResult~failure('MCP_INVALID_JSON')
  if packet~hasIndex('error') then return .RFOperatorResult~failure('MCP_PROTOCOL_ERROR')
  if \packet~hasIndex('result') then return .RFOperatorResult~failure('MCP_NO_RESULT')
  result=packet['result']
  if \result~hasIndex('structuredContent') then return .RFOperatorResult~failure('MCP_NO_STRUCTURED_CONTENT')
  structured=result['structuredContent']
  if \structured~hasIndex('ok') then return .RFOperatorResult~failure('MCP_NO_STATUS')
  if structured['ok']<>.true then return .RFOperatorResult~failure(.RFWebCodec~field(structured,'code','MCP_REJECTED'))
  signal off syntax
  return .RFOperatorResult~success(structured['value'],.RFWebCodec~field(structured,'code','OK'))
transportError:
  return .RFOperatorResult~failure('MCP_NATIVE_TRANSPORT_EXCEPTION_UNKNOWN_OUTCOME')
malformedResponse:
  return .RFOperatorResult~failure('MCP_MALFORMED_RESPONSE_UNKNOWN_OUTCOME')

::requires 'RFOperatorMailbox.cls'
::requires 'RFWebCodec.cls'
::requires 'ApiClient.cls'
::requires 'json.cls'
