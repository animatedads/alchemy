/* Native co-hosted adapter to the existing McpProjectWireService.
   No new protocol, no separate project journal, and no browser authority.
   The operatorPrincipal argument MUST originate from a verified LDAP/private-CA
   server context; never from UI payload, query string or browser header. */
::class RFProjectServiceTransport public
::attribute principal get
::method init
  expose service principal
  use strict arg serviceArg,operatorPrincipal
  if serviceArg==.nil | \serviceArg~hasMethod('DISPATCH') then raise syntax 88.900 array('McpProjectWireService required')
  principal=operatorPrincipal~string~strip
  if principal='' | principal~upper='CHATGPT' | principal~upper='ANONYMOUS' then raise syntax 88.900 array('Verified human principal required')
  service=serviceArg

::method requestsList
  expose service principal
  use arg unreadOnly=.false
  args=.directory~new;args['unreadOnly']=unreadOnly
  result=service~dispatch('PROJECT.REQUESTS.LIST',args,principal)
  if \result~ok then return .RFOperatorResult~failure(result~code)
  payload=result~value
  if payload==.nil | \payload~hasIndex('requests') then return .RFOperatorResult~failure('MALFORMED_MCP_LIST')
  return .RFOperatorResult~success(payload['requests'],'REQUESTS_LISTED')

::method markRead
  expose service principal
  use strict arg requestId
  args=.directory~new;args['requestId']=requestId
  result=service~dispatch('PROJECT.REQUEST.MARK_READ',args,principal)
  if \result~ok then return .RFOperatorResult~failure(result~code)
  return .RFOperatorResult~success(result~value,result~code)

::method requestReply
  expose service principal
  use strict arg requestId,body,requestType
  args=.directory~new;args['requestId']=requestId;args['body']=body;args['requestType']=requestType
  result=service~dispatch('PROJECT.REQUEST.REPLY',args,principal)
  if \result~ok then return .RFOperatorResult~failure(result~code)
  return .RFOperatorResult~success(result~value,result~code)
::method invoke
  expose service principal
  use strict arg toolName,args
  select
    when toolName='project.components.list' then operation='PROJECT.COMPONENTS.LIST'
    when toolName='sphere.check' then operation='SPHERE.CHECK'
    otherwise return .RFOperatorResult~failure('KNOWLEDGE_TOOL_NOT_ALLOWED')
  end
  response=service~dispatch(operation,args,principal)
  if \response~ok then return .RFOperatorResult~failure(response~code)
  return .RFOperatorResult~success(response~value,response~code)

::requires 'RFOperatorMailbox.cls' 
