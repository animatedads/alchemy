/* The parts that need no MVS: the overlays load, the logon screen, the machine that is built from tk5.conf, the jobs' cards.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg root emulator .; bad=0; work="/tmp/aos."random(1,99999); build=.AosBuild~new(root,"/nowhere",work,emulator)
o=build~overlays; call check o~items>=4,"the overlays load"; ids=""; do x over o; ids=ids x~id; call check x~title\==x~id & x~units~items>0,x~id "says what it is"; end; call check ids=" 10-logon 20-services 30-rexx 40-kicks 50-sysplex 60-zos 70-jcl","in order:" ids
call check build~overlay("logon")~id="10-logon","an overlay by its short name"; build~write("layers/applied.txt",.array~of("20-services")); c=build~configure; t=read(c); call check t~pos("offload 07C0")>0 & t~pos("tn3270:")=0 & t~pos(work"/replies.txt")>0,"services are in the configuration"; call check read(work"/replies.txt")~pos("CMD=(00,75)")>0,"and their answer"
call check read(build~configure("tn3270:3270"))~pos("connect=tn3270:3270")>0,"terminals for people"; build~write("layers/applied.txt",.array~new); call check read(build~configure)~pos("offload 07C0 type=3172-3 connect=services: serve=8080,2121,22000-22200"||"0a"x"# ")=0 & build~applied~items=0,"nothing applied"
/* the screen */
s=.LogonScreen~new(root"/overlays/10-logon/screen.map"); p=.S370Panel~new("3279-2"); r=p~write(s~record); do t over .array~of("LLLLL  CCC","TK5 Update 6","Volker Bandke","Juergen Winkelmann","Rob Prins","SYS2.JCLLIB(CREDITS)","Logon ===>","RUNNING  AOS3xx"); call check p~has(t),t; end
call check p~typeHere("HERC01") & p~readModified("7D"x,0)~length=12,"only what was typed is sent"; w=0; do l over s~member; if l~length>71 then w=w+1; end; call check w=0,"no card reaches column 72"
do f over .array~of("aos","probe1","probe2"); do l over .stream~new(root"/overlays/30-rexx/"f".rexx")~arrayin; if l~length>72 then call check .false,f": too long:" l; end; end
/* what a PL/I job printed, taken apart */
q=.AosPl1~new(build); n="0a"x; f="0c"x; job="IEF142I AOSPL1 PL1L P - STEP WAS EXECUTED - COND CODE 0004"n"IEF142I AOSPL1 GO P - STEP WAS EXECUTED - COND CODE 2000"n
text=job||f"    COMPILER DIAGNOSTICS."n" WARNINGS."n"    IEM0227I  X"n" END OF DIAGNOSTICS."n||f"AUTHORIZATION CODE IS         0."n||f||n"ONE  "n||f"TWO"n||f"   BANNER"n"****A   END   JOB"n||f||f
call check q~codes(text)="PL1L=0004 GO=2000","the codes of the steps:" q~codes(text); call check q~printed(text)=="ONE"n||f"TWO"n,"what the program printed:" q~printed(text)~c2x; call check q~messages(text)~countStr(n)=4,"the messages of the compiler"
call check q~codes("IEF272I AOSPL1 LKED P - STEP WAS NOT EXECUTED."n"IEF450I AOSPL1 GO P - ABEND S0C4 U0000"n)="LKED=not-run GO=ABEND S0C4","a step that did not run, and an ABEND"; call check q~printed("nothing")=="","no link, no output"
/* what must not be here */
big=.array~new; address system "find '"root"' -type f -size +200k -o -type f -name '*.changes' -o -type f -name '*.xmi' -o -type f -name '*.state' -o -type f -name jobcard.txt" with output using (big); call check big~items=0,"nothing of others in this folder:" big~toString("L"," ")
address system "rm -rf '"work"'"; say word("PASS FAIL",1+(bad>0)); exit bad>0
check: procedure expose bad; use arg ok,what; if ok then return; bad=bad+1; say "NOT SO:" what; return
read: procedure; use arg f; q=.stream~new(f); q~open("read"); x=q~charin(1,q~chars); q~close; return x
::requires "AosBuild.cls"
::requires "AosPl1.cls"
::requires "LogonScreen.cls"
::requires "S370Display.cls"
