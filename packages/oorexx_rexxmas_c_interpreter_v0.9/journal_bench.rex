/* Timing witness, not a performance acceptance threshold. */
e=.CEngine~new; e~journalTracing=1
src="int main(){int i=0; int x=0; for(i=0;i<1800;i++){x+=i;} return x;}"
d=.CDebugSession~new(src,e)
call time "R"
d~finish
recordSeconds=time("E")
if d~status\=="RETURN" | d~result\=1619100 then raise syntax 93.900 additional("benchmark result")
j=e~recordedJournal; n=j~count
p=j~plain
call time "R"
a=j~atStep(n-1)
one=time("E")
call time "R"
b=j~atStep(n%2)
half=time("E")
call time "R"
d~rewind(n-1)
replay=time("E")
if d~status\=="PAUSE" then raise syntax 93.900 additional("benchmark replay")
vars=d~variables
if a["variables"]~items\=vars~items then raise syntax 93.900 additional("benchmark mismatch")
do i=1 to vars~items
 do k=1 to 8
   if a["variables"][i][k]\==vars[i][k] then raise syntax 93.900 additional("benchmark mismatch")
 end
end
bytes=0
do row over p["steps"]; bytes+=length(row[11]); end
say "STEPS" n "RECORD_SECONDS" recordSeconds "ONE_BACK_SECONDS" one "HALF_BACK_SECONDS" half "REPLAY_SECONDS" replay "DELTA_BYTES" bytes "WEIGHT" p["weight"]
say "PASS journal one-step state matches actual replay"
::requires "src/CInterpreter.cls"
