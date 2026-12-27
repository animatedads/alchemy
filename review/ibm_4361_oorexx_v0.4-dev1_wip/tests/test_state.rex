/* a machine frozen on the way goes on exactly as one that was never stopped.  rexx test_state.rex CONF FOLDER [AT MORE] */
parse arg conf dir at more .
if at="" then do; at=2100000; more=100000; end
a=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet")~build; a~load("0390"); a~run(at)
n=.S370State~save(a,"/tmp/t.state"); say "frozen at" a~cpu~ic", bytes" n
b=.S370Configuration~read(conf)~in(dir)~offline("tn3270 vnet")~build; .S370State~load(b,"/tmp/t.state")
.S370State~save(b,"/tmp/u.state"); if charin("/tmp/t.state",1,n+80)\==charin("/tmp/u.state",1,n+80) then do; say "FAIL: the thawed machine freezes to another file"; exit 1; end
a~run(more); b~run(more); .S370State~save(a,"/tmp/v.state"); .S370State~save(b,"/tmp/w.state")
call stream "/tmp/v.state","C","CLOSE"; if charin("/tmp/v.state",1,n*2)\==charin("/tmp/w.state",1,n*2) then do; say "FAIL: the two futures differ"; exit 1; end
say "PASS same file, and the same state" more "instructions later, PSW" b~cpu~pswString~c2x
::requires "S370State.cls"
::requires "S370Configuration.cls"
