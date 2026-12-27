/* Witness of Claude's published provider, no copied digest implementation. */
numeric digits 40
checks=0
data="00FFAB12"
expect=.directory~new
expect["SHA256"]="9929c9a794b8d4b69f656ffebe7422b14d604617a9cc509b6cebe362d3b1840a"
expect["SHA512"]="776f3be407ae1c2d6cb72781bdc722619e29fdf98f41dabf1c10010ab37b41615d2382db33ba457da6ca6ee0ac670b3bcd25f0747fac4d6738f4f59761499c67"
expect["MD5"]="02bb26fd1c70fa48b3f12adb36397299"
e=.CEngine~new; lib=.COpenSslLibrary~modelled; e~addLibrary(lib)
a=.CEngine~new; a~dialect=.CDialectAix~new; a~addLibrary(.COpenSslLibrary~modelled)
opts=.directory~new; opts["MODE"]="32"
b=.CEngine~new; b~dialect=.CDialectAix~new(opts); b~addLibrary(.COpenSslLibrary~modelled)
do fn over .array~of("SHA256","SHA512","MD5")
  nl="0a"x
  header="openssl/sha.h"; if fn=="MD5" then header="openssl/md5.h"
  len=length(expect[fn])/2
  expected=""
  do i=1 to length(expect[fn]) by 2
    expected=expected||"0x"||substr(expect[fn],i,2)||","
  end
  expected=left(expected,length(expected)-1)
  source="#include <"||header||">"||nl||"int main(){unsigned char in[4]={0,255,171,18}; unsigned char out["||fn||"_DIGEST_LENGTH]; unsigned char expected["||len||"]={"||expected||"}; unsigned char *r="||fn||"(in,4,out);return r==out && memcmp(out,expected,"||len||")==0;}"
  call value e,source,1,"Linux" fn
  call value a,source,1,"AIX64" fn
  call value b,source,1,"AIX32" fn
  j=a~foreignJournal
  call check j[1]["inputs"][1]["data"]==x2c(data),"binary unchanged" fn
  call check j[1]["outputs"][1]["data"]==x2c(expect[fn]),"known-answer output" fn
  call check j[1]["writes"]~items==len,"actual byte writes" fn
  call check j[1]["guestAbi"]["byteOrder"]=="BE","guest BE descriptor" fn
  r=.CEngine~new; r~dialect=.CDialectAix~new; r~addLibrary(.CConnectorLibrary~replay(.COpenSslLibrary~contractForC,j))
  call value r,source,1,"recorded provider" fn
  call refuse r,changestr("171",source,"172"),"CONNECTOR_REPLAY","changed input refused" fn
end
say "PROVIDER" a~foreignJournal[1]["providerId"]
say checks "shared OpenSSL integration assertions"
exit 0
value: procedure expose checks
use arg e,s,want,label
v=e~run(s)
if v\=want then do; say "FAIL" label "got" v "want" want; exit 1; end
checks+=1; say "PASS" label
return
check: procedure expose checks
use arg ok,label
if \ok then do; say "FAIL" label; exit 1; end
checks+=1; say "PASS" label
return
refuse: procedure expose checks
use arg e,s,want,label
signal on syntax name rejected
v=e~run(s)
say "FAIL" label "returned" v; exit 1
rejected:
msg=condition("O")~message
if pos(want,msg)=0 then do; say "FAIL" label "wanted" want "got" msg; exit 1; end
checks+=1; say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
::requires "src/COpenSslLibrary.cls"
