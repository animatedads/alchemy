/* xtp_nodes.rex WORK [after TEXT] -- the MI of tests/xtp_nodes.sh.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 25 Dec 2026. */
parse arg w what text
.local~bad=0; nl="0a"x; f=w"/places"; pl=umiPlacesFrom(charin(f, 1, chars(f)))
job=nl"::routine t public"nl"  use arg a; return a~reverse"nl"::routine talk public"nl"  use arg n; s=0; do i=1 to n; s+=.umiservice~call('ADD', i); end; return s"nl|| ,
 "::routine big public"nl"  use arg n; return copies('y', n)"nl"::routine ask public"nl"  use arg n; return .umiservice~call('BIG', n)~length"nl"::routine asked public"nl"  use arg n; signal on syntax; return .umiservice~call('BIG', n)~length; syntax: return condition('O')~message~pos('carries no longer')>0"nl|| ,
 "::routine asks public"nl"  use arg n; signal on syntax; return .umiservice~call('ADD', copies('1', n)); syntax: return condition('O')~message~pos('carries no longer')>0"nl"::routine endless public"nl"  do forever; end"nl"-- "copies("x", 300000)nl
h=.UmiRemoteHost~new("b", pl, "UKEU"); ignore=h~start; s=h~load(job); d=.Desk~new
if what=="after" then do; call one "abc", "t", "cba", text; pl~close; exit .bad; end
call one "abc", "t", "cba", "first run, a program of 300 KB goes along"
do i=1 to 3; call one "abc"i, "t", ("abc"i)~reverse, "run" i+1; end
call one 20, "talk", 230, "20 messages"
call one 300000, "ask", 300000, "a message answered with 300 KB"
h~provide(.UmiProvision~new~heap(64)); call one 3000000, "big", 3000000, "an answer of 3 MB"
call one 13000000, "big", 13000000, "an answer of 13 MB (dev7)"
a=copies(xrange(), 20480); call one a, "t", a~reverse, "5 MiB there and 5 MiB back, every byte value"
b=.mutableBuffer~new; do i=1 to 26000; b~append(nl"::routine r"i "public"nl"  use arg a"nl"  return a +" i nl); end
s2=s; h~provide(.UmiProvision~new~heap(256)); s=h~load(b~string); call one 1, "r25999", 26000, "a program of" b~length "bytes goes along"; call one 2, "r25998", 26000, "and once more, already there"; s=s2
h~provide(.UmiProvision~new~heap(192)); call one 16777216, "ask", 16777216, "a message answered with 16 MiB, the most this node's own starter carries"
call one 20000000, "asked", "1", "a longer answer is an error for the job, by name"; call one 20000000, "asks", "1", "and a longer question"
h~provide(.UmiProvision~new); m=.Message~new(h, "run", "I", s, "endless", "J", 6, 1, "", 60000); m~start; call SysSleep 2; t=time("E"); h~stop; r=m~result
do 60 until log~pos(" STOPPED zone UKEU")>0; call SysSleep .1; log=charin(w"/a/state/starter.log", 1, chars(w"/a/state/starter.log")); call stream w"/a/state/starter.log", "c", "close"; end
if r~status=="STOPPED" & log~pos(" STOPPED zone UKEU")>0 then say "PASS stopped at the other node," format(time("E")-t,,1)"s"; else do; .local~bad=1; say "FAIL stop:" r~status r~msg; end
pl~close
exit .bad
one:
  parse arg a, e, want, what
  t=time("E"); r=h~run(s, e, "J", random(1, 99999), 1, a, 60000, "", d); ok=(r~output==want | (want~dataType("W") & r~output~length=want))
  if ok then say "PASS" what":" format(time("E")-t,,2)"s"; else do; .local~bad=1; say "FAIL" what":" r~status r~msg; end
  return
::class Desk
::method umiOps; return "ADD BIG"
::method umiService; use arg o, d; if o=="BIG" then return copies("z", d); return d+1
::requires "UmiFabric.cls"
