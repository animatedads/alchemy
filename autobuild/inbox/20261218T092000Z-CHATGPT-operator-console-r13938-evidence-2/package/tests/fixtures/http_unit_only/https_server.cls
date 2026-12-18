/* Deliberately test-only request/response stand-in. NEVER use in an estate namespace. */
::class HttpRequest public
::attribute peerAddress get
::attribute body get
::attribute query get
::method init
  expose meth target path query version headers body keepAlive peerAddress tls principal reqId
  use strict arg meth,target,path,query,version,headers,body,keepAlive,peerAddress,tls,principal,reqId
::method header
  expose headers
  use strict arg key,default=''
  v=headers[key]
  if v==.nil then return default
  return v
::class HttpResponse public
::attribute status get
::attribute body get
::attribute headers get
::method init
  expose status body headers
  use strict arg status,body,contentType='text/plain'
  headers=.directory~new
  headers['Content-Type']=contentType
::method header
  expose headers
  use strict arg key,val
  headers[key]=val
  return self
::method text class
  use strict arg body,status=200
  return .HttpResponse~new(status,body,'text/plain')
::method json class
  use strict arg body,status=200
  return .HttpResponse~new(status,body,'application/json')
