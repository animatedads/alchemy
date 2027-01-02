/* ---- Ringside's own checks begin here ---- */
.local~more=0; .local~person=0
say "2 the person switches a cage on; Ringside finds what is here"
l=.json~fromJson(web("tools/list","{}",at))["result"]["tools"]; n=0; m=0; do t over l; if t["name"]~left(5)=="cage." then n=n+1; if t["name"]~left(9)=="ringside." then m=m+1; end; call same "RC01 the tools of both, 23 or more of the cage",(n>=23) m,"1 15"
g=mcp("ringside.guide",at); call same "RC01 guide says what can be documented here",(g["text"]~pos("here now: a Steel Cage (cage).")>0) (g["text"]~pos("a web site (url)")>0),"1 0"
r=mcp("open",at,"from","pair"); d=r["design"]; r=mcp("start",at,"design",d); do 200; r=mcp("state",at,"design",d); if r["state"]\=="STARTING" then leave; call SysSleep .2; end; call same "the cage stands",r["state"],"UP"
r=mcp("ringside.open",at,"book","shop","url","https://example.org/","product","The shop system"); call same "RC02 a web site without the browser plugin",r["code"] (r["detail"]~pos("browser")>0),"PLUGIN_UNAVAILABLE 1"
r=mcp("ringside.open",at,"book","shop","url","https://example.org/","cage",d,"product","The shop system"); call same "RC02 not both",r["code"],"INVALID_ARGUMENT"
r=mcp("ringside.open",at,"book","shop","cage",d,"product","The shop system","reader","For the clerks and the operators of NODEA and NODEB."); call same "RC02 a book for the cage",r["state"],"OK"
say "3 a task at a terminal: the clerk signs on"
r=rs("begin",at,"book","shop","title","Sign on as a clerk","goal","You reach the shop system from a terminal."); call same "RC03 begin",r["state"],"OK"
r=rs("step",at,"book","shop","verb","open","at","CLERK","value","10.0.10.100"); call same "RC03 the terminal connects",r["text"]~left(10),"WRITTEN 1."; r=rs("expect",at,"book","shop","words","Sign On")
r=rs("step",at,"book","shop","verb","type","label","User","value","CLERK1"); u=r["text"]; r=rs("step",at,"book","shop","verb","type","label","Password","value",""); p=r["text"]
call same "RC03 the user is typed, the password by the desk",(u~pos("CLERK1")>0) (p~left(10)=="WRITTEN 3.") (p~pos("SESAME")=0),"1 1 1"
r=rs("step",at,"book","shop","verb","press","value","ENTER"); r2=rs("expect",at,"book","shop","words","Main Menu"); r3=rs("end",at,"book","shop")
call same "RC03 signed on, and kept",(r["text"]~left(10)=="WRITTEN 4.") r2["state"] r3["state"],"1 OK OK"
say "4 a task at a console, and what is refused"
r=rs("begin",at,"book","shop","title","Put a part into stock","goal","The part is in the table STOCK.")
r=rs("step",at,"book","shop","verb","dance","at","NODEA","value","x"); call same "RC09 a verb that a cage does not know",r["state"] (r["text"]~pos("open type press line happen")>0),"REFUSED 1"
r=rs("step",at,"book","shop","verb","line","at","CLERK","value","DSPMSG"); call same "RC19 line at a terminal names open",r["state"] (r["text"]~pos("is a terminal. Use open")>0),"REFUSED 1"
r=rs("step",at,"book","shop","verb","open","at","NODEA","value","10.0.10.100"); call same "RC19 open at a system names line",r["state"] (r["text"]~pos("verb line, at NODEA")>0),"REFUSED 1"
r=rs("step",at,"book","shop","verb","line","at","NOBODY","value","DSPLIBL"); call same "RC09 a machine that is not there",r["state"],"REFUSED"
r=rs("step",at,"book","shop","verb","line","at","NODEA","value","RUNSQL SQL('INSERT INTO SHOPHA/STOCK VALUES(''BOLT'', 10)')"); call same "RC04 a command at the console",r["text"]~left(10),"WRITTEN 1."
r=rs("step",at,"book","shop","verb","line","at","NODEA","value","RUNSQL SQL('SELECT * FROM SHOPHA/STOCK')"); r2=rs("expect",at,"book","shop","words","No such words here"); r3=rs("expect",at,"book","shop","words","BOLT"); r4=rs("end",at,"book","shop")
call same "RC04 what is seen, and only that",r2["state"] r3["state"] r4["state"],"REFUSED OK OK"
say "5 a recovery plan: the disaster first"
r=rs("begin",at,"book","shop","title","NODEA has lost its power","goal","The clerks work on at NODEB.","kind","runbook")
r=rs("step",at,"book","shop","verb","happen","value","power off NODEA"); call same "RC16 the disaster happens",r["text"]~left(10),"WRITTEN 1."
r=rs("step",at,"book","shop","verb","line","at","NODEB","value","DSPCLUINF"); r2=rs("expect",at,"book","shop","words","PARTITION")
r=rs("step",at,"book","shop","verb","line","at","NODEB","value","CHGCLUNODE SHOPCLU NODEA *CHGSTS"); r=rs("step",at,"book","shop","verb","line","at","NODEB","value","VRYCFG IASP1 *DEV *ON"); r=rs("step",at,"book","shop","verb","line","at","NODEB","value","STRTCPIFC '10.0.10.100'")
r=rs("step",at,"book","shop","verb","open","at","CLERK","value","10.0.10.100"); r3=rs("expect",at,"book","shop","words","NODEB"); r4=rs("end",at,"book","shop")
call same "RC16 the partner is seen as lost, the shop is brought to NODEB, a clerk reaches it",r2["state"] (r["text"]~left(10)=="WRITTEN 6.") r3["state"] r4["state"],"OK 1 OK OK"
r=rs("begin",at,"book","shop","title","Scratch","goal","G"); r=rs("step",at,"book","shop","verb","line","at","NODEA","value","DSPCLUINF"); r2=rs("drop",at,"book","shop")
call same "RC13 begin makes the cage as it was when it was switched on: NODEA has its power again",(r["text"]~pos("WRITTEN 1.")>0) (r["text"]~space~pos("NODEA ACTIVE")>0) r2["state"],"1 1 OK"
say "6 the whole again, in parts"
.local~more=0; .local~person=0; r=rs("check",at,"book","shop"); call same "RC15 check does all three again on a fresh system, in parts, and nothing waits for a person",(r["text"]~pos("3 of 3 proven.")>0) (.more>0) .person,"1 1 0"
r=rs("inorder",at,"book","shop"); r2=rs("inorder",at,"book","shop"); call same "RC18 inorder says how many of the three can be done on one system, and leaves nothing open",(r["state"]) (r["text"]~pos("of 3 can be done one after the other")>0) r2["state"],"OK 1 OK"; say "  inorder:" r["text"]~changestr("0a"x," / ")~left(300)
md=mcp("ringside.print",at,"book","shop","form","MD")["text"]; ll=mcp("ringside.print",at,"book","shop","form","LLM")["text"]; bk=mcp("ringside.read",at,"book","shop")["text"]
call same "RC15 the manual has the three parts",(md~pos("Sign on as a clerk")>0) (md~pos("CLERK1")>0) (md~pos("NODEA has lost its power")>0) (md~pos("CHGCLUNODE SHOPCLU NODEA *CHGSTS")>0) (ll~pos("STRTCPIFC")>0),"1 1 1 1 1"
call same "RC14 the password is in no page and not in the book",md~countStr("SESAME")+ll~countStr("SESAME")+bk~countStr("SESAME"),0
say "6b a machine without power in the middle of the work"
r=mcp("ringside.open",at,"book","order","cage",d,"product","The shop system")
r=rs("begin",at,"book","order","title","Switch NODEA off","goal","NODEA has no power."); r=rs("step",at,"book","order","verb","happen","value","power off NODEA"); r=rs("step",at,"book","order","verb","line","at","NODEB","value","DSPCLUINF"); r=rs("expect",at,"book","order","words","SHOPCLU"); r1=rs("end",at,"book","order")
r=rs("begin",at,"book","order","title","See the cluster at NODEA","goal","You see it."); r=rs("step",at,"book","order","verb","line","at","NODEA","value","DSPCLUINF"); r=rs("expect",at,"book","order","words","SHOPCLU"); r2=rs("end",at,"book","order")
r=rs("begin",at,"book","order","title","See the cluster at NODEB","goal","You see it."); do 6; r=rs("step",at,"book","order","verb","line","at","NODEB","value","DSPCLUINF"); r=rs("expect",at,"book","order","words","SHOPCLU"); end; r3=rs("end",at,"book","order")
call same "RC22 three tasks are written",r1["state"] r2["state"] r3["state"],"OK OK OK"
.local~more=0; r=rs("inorder",at,"book","order"); say "  inorder:" r["text"]~changestr("0a"x," / ")~left(400)
call same "RC22 the refused one stays refused, over several requests",(r["text"]~pos("2 of 3 can be done")=1) (r["text"]~pos("of ""See the cluster at NODEA""")>0) (.more>0),"1 1 1"
r=rs("inorder",at,"book","order","leave","No such task"); call same "RC23 a leaving task that is not there",r["state"] (r["text"]~pos("there is no task ""No such task""")>0),"REFUSED 1"
r=rs("inorder",at,"book","order","leave","See the cluster at NODEB"); call same "RC23 a leaving that does not help changes nothing",(r["text"]~pos("2 of 3 can be done")=1),1
say "7 another customer"
r=mcp("ringside.read",atA,"book","shop"); call same "RC08 another customer has no such book",r["code"],"NOT_FOUND"
r=mcp("ringside.open",atA,"book","mine","cage",d,"product","x"); r=rs("begin",atA,"book","mine","title","T","goal","G"); call same "RC08 and cannot use the first one's cage",r["state"] (r["text"]~pos("NOT_FOUND")>0),"REFUSED 1"
call same "RC10 the cage's steps are charged to the one who asked",used(tom)>1,1
b=mcp("brand.open",at,"from","bikes"); bid="b1";        /* the first brand of this customer */ r=mcp("ringside.open",at,"book","tone","cage",d,"product","The shop system","title","The cheap shop manual"); before=used(tom)
r=rs("voice",at,"book","tone","brand",bid,"channel","web"); call same "RC20 Brand names the word it never uses",r["state"] (r["text"]~pos("What Brand says")>0) (r["text"]~pos("cheap")>0),"OK 1 1"; if r["state"]\=="OK" then say "      " r["code"] r["text"]~left(300)
call same "RC20 the check is charged to Brand's meter",used(tom)>before,1
r=rs("voice",at,"book","tone","brand","b999","channel","web"); call same "RC21 no such brand",(r["state"]\=="OK") (r["text"]~pos("What Brand says")=0),"1 1"
say "8 a long manual and the real Brand"
r=mcp("ringside.open",at,"book","long","cage",d,"product","The shop system"); wrong=0; pad=copies("the state of the cluster is read here ",10)
do i=1 to 18; w="plain"; if i=18 then w="cheap"
  r=rs("begin",at,"book","long","title","Read the cluster" i,"goal","A" w "way:" pad); r=rs("step",at,"book","long","verb","line","at","NODEB","value","DSPCLUINF","note",pad,"warn",pad); if r["text"]~left(8)\=="WRITTEN " then wrong=wrong+1; r=rs("expect",at,"book","long","words","SHOPCLU"); r=rs("end",at,"book","long"); if r["state"]\=="OK" then wrong=wrong+1
end
ck=rs("check",at,"book","long"); md=mcp("ringside.print",at,"book","long","form","MD")["text"]; call same "RC25 a long manual is written and proven",wrong (ck["text"]~pos("18 of 18 proven.")=1) (md~length>20000) (md~length<40000),"0 1 1 1"
before=used(tom); r=rs("voice",at,"book","long","brand",bid,"channel","email"); one=used(tom)-before; parse value r["text"] with "Part 1 of 2:" p1 "Part 2 of 2:" p2
call same "RC25 two parts, and the word is found in the second only",r["state"] (p1~pos("cheap")>0) (p2~pos("cheap")>0) (r["text"]~pos("NOT CHECKED")>0),"OK 0 1 0"
before=used(tom); r=rs("voice",at,"book","tone","brand",bid,"channel","email"); call same "RC25 two parts cost twice what one costs",(used(tom)-before>0) (one=2*(used(tom)-before)),"1 1"
r=rs("voice",at,"book","tone","brand",bid,"channel","emial"); call same "RC26 a misspelt channel is Brand's finding",(r["text"]~pos("NO_CHANNEL")>0) (r["text"]~pos("emial")>0),"1 1"
r=mcp("stop",at,"design",d)
