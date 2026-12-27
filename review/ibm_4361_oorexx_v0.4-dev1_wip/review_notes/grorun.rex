numeric digits 20
parse arg conf state job snap svg
m=.S370Configuration~read(conf)~in("/home/claude/s370/plain")~offline~build; .S370State~load(m,state,"changed"); h=.sh~new; op=m~connection("0009"); op~listener=h
do c over m~connections; if c~isA(.S370PanelConnection) then c~switchOn; end; op~say("V 1C0,ONLINE"); m~run(500000); x=.array~new; do l over .stream~new(job)~arrayin; x~append(.S370Text~toEbcdic(l)); end; m~channels~device("000C")~deck(x)
do until h~ended; w=m~run(100000); if w\=="LIMIT" then say w m~cpu~reason; end; do 20; m~run(100000); end
.S370State~save(m,snap); p=m~channels~device("01C0")~panel; call SysFileDelete svg; call charout svg,.S370PanelPicture~svg(p); call charout svg; say time() "END" m~cpu~ic
::options digits 20
::class sh
::attribute ended
::method init; self~ended=0
::method line; use arg s; if s~pos("IST")=0 then say time() s~strip("T"); if s~pos("$HASP395 GROWTH")>0 | s~pos("IEF452I GROWTH")>0 then self~ended=1
::requires "S370State.cls"
::requires "S370Configuration.cls"
