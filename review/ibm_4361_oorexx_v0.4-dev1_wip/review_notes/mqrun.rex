/* stop LANPING if it is there, run the job by the clock on the wall when it reaches the network */
numeric digits 20
parse arg conf state job snap .
m=.S370Configuration~read(conf)~in("/home/claude/s370/plain")~offline~build; .S370State~load(m,state,"changed"); h=.sh~new(m); op=m~connection("0009"); op~listener=h
if state~pos("settled2")>0 then do; op~say("P LANPING"); do until h~ended; m~run(100000); end; .S370State~save(m,"/tmp/ready.state"); end
h~ended=0; x=.array~new; do l over .stream~new(job)~arrayin; x~append(.S370Text~toEbcdic(l)); end; m~channels~device("000C")~deck(x)
do until h~ended; if m~channels~device("0600")~isA(.S370Lan) then nop; w=m~run(100000); if w\=="LIMIT" then say w m~cpu~reason; end
do 20; m~run(100000); end; if snap\=="" then .S370State~save(m,snap); say time() "END" m~cpu~ic
::options digits 20
::class sh
::attribute ended
::method init; expose m; use arg m; self~ended=0
::method line; expose m; use arg s; if s~pos("IST")=0 then say time() s~strip("T"); if s~pos("RUNLIVE")>0 | s~pos("MASLIVE ")>0 then m~cpu~paced=.true; if s~pos("$HASP395 LANPING")>0 | s~pos("$HASP395 MQBUILD")>0 then self~ended=1
::requires "S370State.cls"
::requires "S370Configuration.cls"
