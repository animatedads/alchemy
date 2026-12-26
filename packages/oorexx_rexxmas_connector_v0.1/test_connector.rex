numeric digits 40
checks=0
site=.directory~new; site["guestAbi"]="aix-power64-be"; site["engine"]="C"; site["line"]=17; site["step"]=57
opts=.directory~new; opts["bits"]=32; opts["signed"]=0
n=.ParamContract~new("n","INT",opts)
opts=.directory~new; opts["lengthParam"]="n"
src=.ParamContract~new("src","BYTES_IN",opts)
opts=.directory~new; opts["count"]=4; opts["exact"]=1
dest=.ParamContract~new("dst","BYTES_OUT",opts)
opts=.directory~new; opts["argument"]="dst"
ret=.ParamContract~new("ret","RETURN_ARG",opts)
contract=.LibraryContract~new("fixture","1")
contract~addFunction(.FunctionContract~new("transform",.array~of(n,src,dest),ret))
provider=.Fixture~new("model","MODELLED","linux-x86_64-le")
c=.LibraryConnector~new(contract,provider)
args=.directory~new; args["n"]=4; args["src"]="00FFAB12"x; args["dst"]=4
r=c~call("transform",args,site)
call check r~returnValue=="dst","returned guest argument name"
call check r~outputs["dst"]=="00FFAB12"x,"opaque binary unchanged"
call check c~journal[1]["replayable"]==0,"pending output not replayable"
c~finishWrites(1,.array~of(17,18))
j=c~journal
call check j[1]["replayable"]==1,"committed output replayable"
call check j[1]["writes"][2]==18,"guest audit IDs retained"
call check j[1]["inputs"][2]["sha256"]==.ConnectorHash~sha256(args["src"]),"input digest"
call check j[1]["guestAbi"]=="aix-power64-be" & j[1]["providerAbi"]=="linux-x86_64-le","distinct guest/provider ABI"
enc=.ConnectorCodec~encode(j)
call check pos("0a"x,enc)=0,"single-line capture"
call check .ConnectorCodec~encode(.ConnectorCodec~decode(enc))==enc,"cold codec roundtrip"
j[1]["inputs"][2]["data"]="tamper"
call check c~journal[1]["inputs"][2]["data"]==args["src"],"journal detached"
replay=.RecordedProvider~new(.ConnectorCodec~decode(enc))
c2=.LibraryConnector~new(contract,replay)
r=c2~call("transform",args,site)
call check r~outputs["dst"]=="00FFAB12"x,"exact offline replay"
c2~finishWrites(1,.array~of(19))
call check replay~cursor=2,"ordered replay cursor"
call check refuses(c2,"transform",args,site),"replay EOF refused"
rp=.RecordedProvider~new(c~journal); c3=.LibraryConnector~new(contract,rp)
bad=args~copy; bad["src"]="00FFAB13"x
call check refuses(c3,"transform",bad,site),"divergent input refused"
call check rp~cursor=1,"divergence does not consume"
bad=args~copy; bad["n"]=3
call check refuses(c,"transform",bad,site),"invalid input extent"
bad=args~copy; bad["dst"]=3
call check refuses(c,"transform",bad,site),"insufficient output capacity"
bad=args~copy; bad["n"]=-1
call check refuses(c,"transform",bad,site),"negative unsigned"
call check refuses(c,"other",args,site),"unlisted function refused"
c~override("transform",.Broken~new("broken","DUMMY","canonical"))
call check refuses(c,"transform",args,site),"excess provider output refused"
last=c~journal; call check last[last~items]["status"]=="FAULT","provider fault classified"
call check .ConnectorHash~sha256("")=="e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","SHA empty"
call check .ConnectorHash~sha256("abc")=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","SHA abc"
call check .ConnectorHash~sha256("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq")=="248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1","SHA multiple blocks"
call check c2x(.ConnectorInteger~encode(4294967295,32,0,"BE"))=="FFFFFFFF","uint32 BE upper limit"
call check c2x(.ConnectorInteger~encode(305419896,32,0,"LE"))=="78563412","LE conversion"
call check .ConnectorInteger~decode("12345678"x,32,0,"BE")==305419896,"BE decode"
call check .ConnectorInteger~decode("0000000000000080"x,64,1,"LE")=="-9223372036854775808","signed 64 min"
call check .ConnectorInteger~decode("FFFFFFFFFFFFFFFF"x,64,0,"BE")=="18446744073709551615","uint64 max"
c4=.LibraryConnector~new(contract,provider)
r=c4~call("transform",args,site)
call check refuses(c4,"transform",args,site),"pending write blocks next call"
c4~finishWrites(1,.array~new,0)
call check c4~journal[1]["status"]=="FAULT" & c4~journal[1]["replayable"]==0,"failed guest commit nonreplayable"
rp=.RecordedProvider~new(c~journal); c5=.LibraryConnector~new(contract,rp)
otherSite=site~copy; otherSite["guestAbi"]="linux-le"
call check refuses(c5,"transform",args,otherSite),"replay ABI mismatch"
call check rp~cursor==1,"ABI divergence preserves cursor"
options=.directory~new; options["secret"]=1
secret=.ParamContract~new("secret","CSTRING_IN",options)
secretContract=.LibraryContract~new("secret","1")
secretContract~addFunction(.FunctionContract~new("secret",.array~of(secret),.ParamContract~new("r","VOID")))
secretConnector=.LibraryConnector~new(secretContract,provider)
secretArgs=.directory~new; secretArgs["secret"]="NEVER_LOG_THIS"
call check refuses(secretConnector,"secret",secretArgs,site),"secret contract refused before provider"
call check pos(c2x("NEVER_LOG_THIS"),.ConnectorCodec~encode(secretConnector~journal))=0,"no secret bytes in event"
frozen=.ConnectorCodec~freeze(.ConnectorCodec~decode(enc))
call check .ConnectorCodec~encode(.ConnectorCodec~thaw(frozen))==enc,"cold freeze exact"
call check badFreeze(left(frozen,length(frozen)-1)||"F"),"cold freeze tamper refused"
call check badCode("A1:S2:00"),"truncated codec refused"
call check badCode("D2:S1:61S1:62S1:61S1:63"),"duplicate map key refused"
opts=.directory~new; opts["bits"]=64; opts["signed"]=1
ic=.LibraryContract~new("numeric","1")
ic~addFunction(.FunctionContract~new("number",.array~of(.ParamContract~new("x","INT",opts),.ParamContract~new("y","INT_OUT",opts)),.ParamContract~new("rc","INT",opts)))
nc=.LibraryConnector~new(ic,.NumericFixture~new("numeric","MODELLED","canonical"))
nv=.directory~new; nv["x"]="-9223372036854775808"; nv["y"]=1
nr=nc~call("number",nv,site)
call check nr~returnValue==0 & nr~outputs["y"]==nv["x"],"INT_OUT signed 64 exact"
nc~finishWrites(1,.array~of(20))
nc~override("number",.NumericDummy~new("fault","DUMMY","canonical"))
nr=nc~call("number",nv,site)
call check nr~returnValue==-5 & nr~outputs["y"]==0,"per-function dummy override"
nc~finishWrites(2,.array~of(21))
call check nc~journal[2]["providerKind"]=="DUMMY","dummy provenance"
say "COLD_EVIDENCE_SHA256" .ConnectorHash~sha256(enc)
say checks "connector assertions"
exit 0
check: procedure expose checks
use arg ok,msg
if \ok then do; say "FAIL" msg; exit 1; end
checks+=1; say "PASS" msg
return
refuses: procedure
use arg c,name,args,site
signal on syntax name rejected
r=c~call(name,args,site)
return 0
rejected:
return 1
badFreeze: procedure
use arg value
signal on syntax name invalidFreeze
x=.ConnectorCodec~thaw(value)
return 0
invalidFreeze:
return 1
badCode: procedure
use arg value
signal on syntax name invalidCode
x=.ConnectorCodec~decode(value)
return 0
invalidCode:
return 1
::requires "RexxmasConnector.cls"
::class Fixture subclass LibraryProvider
::method invoke
  use strict arg name,values
  o=.directory~new; o["dst"]=values["src"]
  return .ConnectorResult~new("dst",o)
::class Broken subclass LibraryProvider
::method invoke
  use strict arg name,values
  o=.directory~new; o["dst"]="0123456"
  return .ConnectorResult~new("dst",o)

::class NumericFixture subclass LibraryProvider
::method invoke
  use strict arg name,values
  o=.directory~new; o["y"]=values["x"]
  return .ConnectorResult~new(0,o)
::class NumericDummy subclass LibraryProvider
::method invoke
  use strict arg name,values
  o=.directory~new; o["y"]=0
  return .ConnectorResult~new(-5,o)
