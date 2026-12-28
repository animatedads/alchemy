/* Actual Linux Foreign Runtime provider for a small stateless shared contract.
   Architecture Tom Dyer. Native execution must be in trusted isolated MI.
   It reuses the qualified CForeignLibc provider, never arbitrary symbols. */
::requires "CConnectorLibrary.cls"
::requires "CForeignLibc.cls"
::class CConnectorLibc public subclass LibraryProvider
::method init
  expose native
  use strict arg root="."
  native=.CForeignLibc~new(root)
  self~init:super(native~identity,"NATIVE","linux-x86_64-le-lp64")
::method close
  expose native
  native~close
::method contract class
  c=.LibraryContract~new("libc.checked","1")
  o=.directory~new; o["bits"]=64; o["signed"]=0
  size=.ParamContract~new("n","INT",o); sizeRet=.ParamContract~new("ret","INT",o)
  o=.directory~new; o["bits"]=32; o["signed"]=1
  intRet=.ParamContract~new("ret","INT",o)
  s=.ParamContract~new("s","CSTRING_IN")
  t=.ParamContract~new("t","CSTRING_IN")
  c~addFunction(.FunctionContract~new("strlen",.array~of(s),sizeRet))
  c~addFunction(.FunctionContract~new("strcmp",.array~of(s,t),intRet))
  o=.directory~new; o["lengthParam"]="n"
  a=.ParamContract~new("a","BYTES_IN",o); b=.ParamContract~new("b","BYTES_IN",o)
  c~addFunction(.FunctionContract~new("memcmp",.array~of(a,b,size),intRet))
  return c
::method invoke
  expose native
  use strict arg name,values
  select
    when name=="strlen" then args=.array~of(values["s"]||"00"x)
    when name=="strcmp" then args=.array~of(values["s"]||"00"x,values["t"]||"00"x)
    when name=="memcmp" then args=.array~of(values["a"],values["b"],values["n"])
    otherwise raise syntax 93.900 additional("CONNECTOR_PROVIDER: libc symbol not allowed")
  end
  answer=native~invokeChecked(name,args)
  if name=="memcmp" | name=="strcmp" then answer=sign(answer)
  return .ConnectorResult~new(answer)
