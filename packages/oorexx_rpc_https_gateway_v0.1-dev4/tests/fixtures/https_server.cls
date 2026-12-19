/* Test-only HTTP shapes matching HttpsServer v0.4.8 public request/response
 * boundary. NEVER deployed with the production Gateway. */
::class HttpRequest public
::attribute method get
::attribute target get
::attribute path get
::attribute headers get
::attribute body get
::attribute peerAddress get
::attribute tlsProtocol get
::attribute tlsGeneration get
::attribute context get
::method init
  expose method target path headers body peerAddress tlsProtocol tlsGeneration context
  use strict arg method, target, path, query, version, headers, body, keepAlive, peerAddress='', tlsProtocol='', tlsCipher='', tlsGeneration=0
  context=.nil
::method header
  expose headers
  use strict arg name, defaultValue=''
  if headers~hasIndex(name~lower) then return headers[name~lower]
  return defaultValue
::method attachContext
  expose context
  use strict arg value
  context=value
  return self
::class HttpExchangeContext public
::attribute requestId get
::method init
  expose requestId
  use strict arg requestId, request
::class HttpResponse public
::attribute status get
::attribute headers get
::attribute body get
::method init
  expose status headers body
  use strict arg status, body='', contentType='text/plain; charset=utf-8'
  headers=.Directory~new
  headers['Content-Type']=contentType
::method header
  expose headers
  use strict arg name, value
  headers[name]=value
::method text class
  use strict arg text='', status=200, contentType='text/plain; charset=utf-8'
  return .HttpResponse~new(status,text,contentType)
::method json class
  use strict arg text='{}', status=200
  return .HttpResponse~new(status,text,'application/json; charset=utf-8')
::method empty class
  use strict arg status=204
  return .HttpResponse~new(status)
