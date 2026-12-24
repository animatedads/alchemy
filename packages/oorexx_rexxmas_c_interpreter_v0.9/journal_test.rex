/* Independent KL10 and full-snapshot witnesses, no compilation. */
e=.CEngine~new; e~variableTracing=1; e~journalTracing=1
src='#include <stdio.h>'||"0a"x||'#include <stdlib.h>'||"0a"x||'int main(){int *p=malloc(sizeof(int)); *p=9; puts("hi"); int x=*p; free(p); return x;}'
d=.CDebugSession~new(src,e); d~finish
call check d~status=="RETURN" & d~result=9,"source result"
j=e~recordedJournal
call check j~count=e~variableTrace~items,"all boundaries recorded"
c=d~capture
call check c["recording"]["schema"]=="C_RECORDING/1","capture schema"
call check plain(c),"capture recursively plain"
r=.CRecordedJournal~fromPlain(c["recording"])
call check r~count=j~count,"plain recording reconstructs in a new object"
kl=.JournalPointedState~new(.nil,"witness"); pts=.array~new
do row over e~variableTrace
  ed=kl~beginEdit; ed~put("row",.json~toJSON(row[5])); pts~append(ed~commit)
end
do n=j~count to 1 by -1
  a=r~atStep(n); b=e~variableTrace[n]
  if a["variables"]~items\=b[5]~items then raise syntax 93.900 additional("variable count mismatch")
  do i=1 to b[5]~items
     do k=1 to 8
       if a["variables"][i][k]\==b[5][i][k] then raise syntax 93.900 additional("variable mismatch" n i k)
     end
  end
end
call check 1,"every boundary matches legacy trace byte for byte"
do i=1 to 200
  n=random(1,j~count)
  a=r~atStep(n); b=e~variableTrace[n]
  kl~journalMoveTo(pts[n])
  /* encoding normalizes numeric display as string before the KL10 witness */
  old=.json~fromJSON(kl~at("row"))
  if old~items\=a["variables"]~items then raise syntax 93.900 additional("KL10 count differs")
  do k=1 to old~items
    do m=1 to 8
      if old[k][m]\==a["variables"][k][m] then raise syntax 93.900 additional("KL10 row differs")
    end
  end
end
call check 1,"200 random jump comparisons against unmodified KL10 journal"
a=r~heapPage(j~count); found=0; expired=0
do row over a["rows"]
  if row[1]=="B" & row[2]=="heap1[0]" & row[3]=="9<uchar>" & row[4]>0 then found=1
  if row[1]=="H" & row[2]=="heap1" & row[3]=="expired" then expired=1
end
call check found & expired,"heap bytes and expired allocation retain writer provenance"
call check r~heapPage(1)["total"]=0,"heap absent before malloc"
call check r~atStep(1)["outputLength"]=0 & r~atStep(j~count)["outputLength"]=3,"output reversible by length"
call check d~position=23 & d~result=9,"inspection does not run source"
call check c["faultCoordinates"]~items=1 & c["faultCoordinates"][1][1]=="allocation","stateless fault coordinate exported"
bad=c["recording"]~copy; bad["count"]+=1
call check refuses(bad),"incomplete step list refused"
bad=c["recording"]~copy; bad["engine"]="0.8"
call check refuses(bad),"wrong engine version refused"
bad=c["recording"]~copy; bad["steps"]=bad["steps"]~copy; bad["steps"][1]=bad["steps"][1]~copy; bad["steps"][1][11]="9:short"
call check refuses(bad),"malformed delta refused"
/* Serialize the plain data using the stock JSON library, with scalar bytes
   encoded as hex so numeric identity and literal escapes cannot change. */
body=.json~toJSON(encode(c))
loaded=decode(.json~fromJSON(body))
reopened=.CRecordedJournal~fromPlain(loaded["recording"])
call check reopened~atStep(j~count)["outputLength"]=3 & loaded["result"]=9,"plain capture roundtrip through text"
f=.CRecordingEnvelope~freeze(c)
g=.CRecordingEnvelope~load(f)
call check .CRecordingEnvelope~freeze(g)==f,"cold freeze exact deterministic roundtrip"
call check .CRecordedJournal~fromPlain(g["recording"])~atStep(j~count)["outputLength"]=3,"cold reopen without source execution"
call check frozenRefuses(left(f,length(f)-1)),"truncated digest refused"
mut=overlay("Z",f,20)
call check frozenRefuses(mut),"altered evidence refused"
call check .CBenchSHA256~digest("abc")=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","SHA-256 known vector"
e=.CEngine~new; e~journalTracing=1; e~journalLimit=2
d=.CDebugSession~new("int main(){return 1;}",e); d~finish
call check d~status=="REFUSE" & pos("LIMIT_JOURNAL",d~result)>0,"budget refusal explicit"
say "Journal checks complete"
exit 0
::routine check
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::routine plain
 use strict arg v
 if v==.nil then return 1
 if v~isA(.string) then return 1
 if v~isA(.array) then do
   do x over v; if \plain(x) then return 0; end
   return 1
 end
 if v~isA(.directory) then do
   do k over v~allIndexes; if \plain(v[k]) then return 0; end
   return 1
 end
 return 0
::routine refuses
 use strict arg rec
 signal on syntax name refused
 j=.CRecordedJournal~fromPlain(rec)
 return 0
 refused:
 return 1
::routine frozenRefuses
 use strict arg text
 signal on syntax name refused
 x=.CRecordingEnvelope~load(text)
 return 0
 refused:
 return 1
::routine encode
 use strict arg v
 if v==.nil then return .nil
 if v~isA(.string) then return .JsonString~new("X"||c2x(v))
 if v~isA(.array) then do
   a=.array~new; do x over v; a~append(encode(x)); end; return a
 end
 a=.directory~new; do k over v~allIndexes; a[k]=encode(v[k]); end; return a
::routine decode
 use strict arg v
 if v==.nil then return .nil
 if v~isA(.string) then return x2c(substr(v,2))
 if v~isA(.array) then do
   a=.array~new; do x over v; a~append(decode(x)); end; return a
 end
 a=.directory~new; do k over v~allIndexes; a[k]=decode(v[k]); end; return a
::requires "src/CInterpreter.cls"
::requires "tests/lib/JournalPointedState.cls"
::requires "json.cls"
