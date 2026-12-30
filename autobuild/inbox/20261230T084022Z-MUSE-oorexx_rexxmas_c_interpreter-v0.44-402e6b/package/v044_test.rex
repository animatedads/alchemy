/* v0.44 tests. Architecture: Tom Dyer. C v0.1-v0.35: Luna / ChatGPT,
   v0.36 Claude (Fable 5.2), v0.37+ Muse. No external compiler is
   invoked. Audit-journal compaction: the journal is stored as
   dictionary/delta rows (interned address/owner/value strings with a
   bounded dictionary and inline fallback, one-byte action codes,
   implicit id, steps/line/previous-writer deltas, before==after
   stored once) and auditRow/auditEvents return the same nine-field
   rows as v0.43. engine~auditBytes witnesses the retained size.
   auditLimit/stepLimit defaults and LIMIT_AUDIT semantics are
   unchanged; 00040 still refuses LIMIT_AUDIT by name. */
nl="0a"x
/* exact counts and retained size on the 4-queens board (00040 shape) */
e=.CEngine~new
src="#include <stdlib.h>"||nl||"int N;"||nl||"int *t;"||nl||"int main(){t=calloc(16,sizeof(int));go(0,0,0);return N;}"||nl
src=src||"int chk(int x,int y){int i;int r;for(r=i=0;i<4;i++){r=r+t[x+4*i];r=r+t[i+4*y];if(x+i<4 & y+i<4)r=r+t[x+i+4*(y+i)];if(x+i<4 & y-i>=0)r=r+t[x+i+4*(y-i)];if(x-i>=0 & y+i<4)r=r+t[x-i+4*(y+i)];if(x-i>=0 & y-i>=0)r=r+t[x-i+4*(y-i)];}return r;}"||nl
src=src||"int go(int n,int x,int y){if(n==4){N++;return 0;}for(;y<4;y++){for(;x<4;x++)if(chk(x,y)==0){t[x+4*y]++;go(n+1,x,y);t[x+4*y]--;}x=0;}return 0;}"||nl
call ck e~auditBytes=0,"auditBytes is zero before a run"
call ck e~run(src)=2,"4-queens heap board result"
call ck e~steps=201303 & e~auditCount=111446,"4-queens step and audit counts unchanged by compaction"
call ck e~auditBytes=2126442,"4-queens retained journal is exactly 2126442 bytes (19.1 per event, dictionary allowance included)"
call ck e~auditBytes/e~auditCount<25,"4-queens retained bytes per event well under the v0.43 packed form (61.6 measured)"
/* row identity: random, sequential and chunk-boundary access, strict */
rows=e~auditEvents
ok=1
do i over .array~of(111446,1,255,256,257,511,512,513,1000,50000,111445,2,3,258,514,768,769)
  r=e~auditRow(i)
  do f=1 to 9
    if r[f]\==rows[i][f] then ok=0
  end
end
call ck ok,"auditRow strict-identical to materialised journal across chunk boundaries"
ok=1
do i=250 to 520
  r=e~auditRow(i)
  do f=1 to 9
    if r[f]\==rows[i][f] then ok=0
  end
end
call ck ok,"auditRow sequential scan strict-identical across chunk boundaries"
ok=1
do i=rows~items to 1 by -997
  r=e~auditRow(i)
  do f=1 to 9
    if r[f]\==rows[i][f] then ok=0
  end
end
call ck ok,"auditRow reverse random access strict-identical"
call ck e~auditRow(0)==.nil & e~auditRow(e~auditCount+1)==.nil,"auditRow outside the journal is nil"
call ck rows[1][1]=="1" & rows[1][3]=="WRITE" & rows[1][4]=="global:N" & rows[1][9]=="0","row id and previous link keep decimal-string form"
/* fib: per-invocation labels, dictionary bound reached, still smaller */
e=.CEngine~new
call ck e~run("int fib(int n){if(n<2)return n;return fib(n-1)+fib(n-2);}int main(){return fib(20);}")=6765,"fib(20) recursion result"
call ck e~steps=273638 & e~auditCount=98509,"fib(20) step and audit counts unchanged"
call ck e~auditBytes=4312840,"fib(20) retained journal is exactly 4312840 bytes (43.8 per event; v0.43 packed form 65.2)"
/* heap byte rows and previous-writer links are the general ones */
e=.CEngine~new
call ck e~run("#include <stdlib.h>"||nl||"int main(){int *t=calloc(4,sizeof(int));t[3]=7;int x=t[3]+1;free(t);return x;}")=8,"heap int write and read result"
ev=e~auditEvents
call ck ev[20][3]=="WRITE" & ev[20][4]=="heap1[12]" & ev[20][7]=="0<uchar>" & ev[20][8]=="7<uchar>" & ev[20][9]=="14","heap int write byte row with calloc writer link"
call ck ev[25][3]=="READ" & ev[25][4]=="heap1[12]" & ev[25][7]=="7<uchar>" & ev[25][8]=="7<uchar>" & ev[25][9]=="20","heap int read byte row linked to its writer"
call ck ev[44][3]=="EXPIRE" & ev[44][4]=="heap1[12]" & ev[44][7]=="7<uchar>" & ev[44][8]=="<expired>" & ev[44][9]=="20","heap byte expiry row linked to its writer"
/* bounded dictionary: rows identical at any bound, including zero */
prog="int fib(int n){if(n<2)return n;return fib(n-1)+fib(n-2);}int main(){int a[3]={4,5,6};return fib(10)+a[2];}"
base=.CEngine~new; call ck base~run(prog)=61,"dictionary-bound comparison program result"
baseRows=base~auditEvents
do cap over .array~of(0,1,4,64)
  e=.CEngine~new; e~auditDictLimit=cap
  call ck e~run(prog)=61 & e~auditCount=base~auditCount,"result and audit count identical with auditDictLimit" cap
  rows=e~auditEvents; ok=1
  do i=1 to rows~items
    do f=1 to 9
      if rows[i][f]\==baseRows[i][f] then ok=0
    end
  end
  call ck ok,"every row strict-identical with auditDictLimit" cap
end
call badDictLimit -1,"negative auditDictLimit refused by name"
call badDictLimit "x","non-numeric auditDictLimit refused by name"
/* .nil fields, unknown actions and non-canonical links round-trip */
e=.CEngine~new
id1=e~record("CUSTOM_ACTION","somewhere",.nil,.nil,0)
id2=e~record("CUSTOM_ACTION","somewhere","before","after","05")
id3=e~record("READ","somewhere",.nil,"after",.nil)
id4=e~record("WRITE","elsewhere","same","same",-3)
rows=e~auditEvents
call ck id1=1 & id2=2 & id3=3 & id4=4,"record returns sequential ids"
call ck rows[1][3]=="CUSTOM_ACTION" & rows[1][7]==.nil & rows[1][8]==.nil & rows[1][9]=="0","unknown action with nil before and after round-trips"
call ck rows[2][7]=="before" & rows[2][8]=="after" & rows[2][9]=="05","non-canonical previous link preserved exactly"
call ck rows[3][7]==.nil & rows[3][8]=="after" & rows[3][9]==.nil,"nil before and nil previous link round-trip"
call ck rows[4][7]=="same" & rows[4][8]=="same" & rows[4][9]=="-3","equal before/after and negative previous link round-trip"
call ck e~auditRow(2)[9]=="05" & e~auditRow(3)[7]==.nil,"random access agrees on nil and non-canonical fields"
/* a row longer than the auditRow window, inline and interned */
longName=copies("a",9000)
e=.CEngine~new; e~auditDictLimit=0
call badOn e,"int main(){int "||longName||";return "||longName||";}","UB_UNINITIALIZED","long-name uninitialized read refused with inline journal"
r=e~auditRow(e~auditCount)
call ck pos(longName,r[4])>0 & r[3]=="FAULT","auditRow reads an inline row longer than its window"
call ck r[4]==e~auditEvents[e~auditCount][4],"long inline row agrees with materialised journal"
e=.CEngine~new
call badOn e,"int main(){int "||longName||";return "||longName||";}","UB_UNINITIALIZED","long-name uninitialized read refused with interned journal"
r=e~auditRow(e~auditCount)
call ck pos(longName,r[4])>0 & r[4]==e~auditEvents[e~auditCount][4],"long interned row agrees with materialised journal"
/* engine reuse: dictionary and journal reset per run */
e=.CEngine~new
call ck e~run(prog)=61,"first run on reused engine"
firstBytes=e~auditBytes; firstRows=e~auditEvents
call ck e~run(prog)=61 & e~auditBytes=firstBytes,"second run on reused engine retains identical journal size"
rows=e~auditEvents; ok=rows~items=firstRows~items
do i=1 to rows~items
  do f=1 to 9
    if rows[i][f]\==firstRows[i][f] then ok=0
  end
end
call ck ok,"second run rows strict-identical to first run"
/* audit disabled: no journal retained */
e=.CEngine~new; e~auditEnabled=0
call ck e~run(prog)=61 & e~auditCount=0 & e~auditBytes=0,"audit disabled retains no journal"
/* defaults and named limit refusals unchanged */
e=.CEngine~new
call ck e~stepLimit=4000000 & e~auditLimit=2000000 & e~cellLimit=100000 & e~auditDictLimit=4096,"default budgets unchanged in v0.44, dictionary bound 4096"
call badLim "int main(){int i=0;while(1){i++;}return i;}","LIMIT_AUDIT",1000,"runaway program refuses LIMIT_AUDIT by name at the event-count limit"
call badLim "int main(){int i=0;while(1){i++;}return i;}","LIMIT_STEPS",0,"runaway program refuses LIMIT_STEPS by name"
/* Bench API state witnesses auditBytes */
api=.CBenchAPI~new
req=.directory~new; req["op"]="open"; req["source"]="int main(){int x=3;return x+1;}"
st=api~dispatch(req)
req=.directory~new; req["op"]="finish"
st=api~dispatch(req)
call ck st["status"]=="RETURN" & st["auditCount"]>0 & st["auditBytes"]>0,"Bench state reports auditCount and auditBytes"
say "PASS v0.44 audit-journal compaction, identical rows, witnessed retained size"
exit 0
::routine badDictLimit
 use strict arg v,msg
 e=.CEngine~new
 signal on syntax name dictbadok
 e~auditDictLimit=v
 call ck 0,msg
 return
dictbadok:
 c=condition("O")
 if pos("API_ARGUMENT",c~message)=0 then say "DETAIL" c~message
 call ck pos("API_ARGUMENT",c~message)>0,msg
::routine badOn
 use strict arg e,source,reason,msg
 signal on syntax name badonok
 e~run(source)
 call ck 0,msg
 return
badonok:
 c=condition("O")
 if pos(reason,c~message)=0 then say "DETAIL" c~message
 call ck pos(reason,c~message)>0,msg
::routine badLim
 use strict arg source,reason,auditLim,msg
 e=.CEngine~new
 if auditLim>0 then e~auditLimit=auditLim
 else e~stepLimit=1000
 signal on syntax name badlimok
 e~run(source)
 call ck 0,msg
 return
badlimok:
 c=condition("O")
 if pos(reason,c~message)=0 then say "DETAIL" c~message
 call ck pos(reason,c~message)>0,msg
 if auditLim>0 then call ck e~auditCount=auditLim,"journal holds exactly the auditLimit events at refusal, never truncated"
::routine ck
 use strict arg ok,msg
 if \ok then do; say "FAIL" msg; raise syntax 93.900 additional(msg); end
 say "PASS" msg
::requires "CInterpreter.cls"
::requires "CBenchAPI.cls"
