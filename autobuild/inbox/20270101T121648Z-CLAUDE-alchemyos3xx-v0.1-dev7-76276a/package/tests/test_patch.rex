/* The patch app without MVS: a made-up member is "printed" by a build of straw; the card is found by its fingerprint, our cards get numbers
   in front of it, the card comes back with the new label; and what must stop the build stops it.
   Architecture: Tom Dyer. Code: Claude (Fable 5.2). */
bad=0; n="0a"x
m=.array~of("FIRST    SR    R1,R1               A CARD","OLD      LA    R2,4                THE ONE THAT IS REPLACED","         BR    R14                 THE LAST")
seq=.array~of("T0001000","T0002000","T0003000"); text="JES2 JOB LOG"n"IEF236I ALLOC. FOR AOSPATCH PRINT"n; do i=1 to 3; text=text||m[i]~left(72)||seq[i]||n; end; text=text"//AOSPATCH-END"n
fp=.AosPatch~print(m[2]); call check fp~length=64 & fp==.AosPatch~print(m[2]~left(71)"X"),"the fingerprint is of columns 1 to 71"
patch=.array~of("* a patch","LIBRARY MY.SOURCE","MEMBER THING","CARD OLD","FINGERPRINT" fp,"LABEL NEWNAME","INSERT","OLD      B     OURS                OUR FIRST","OURS     SR    R0,R0               OUR SECOND","END")
b=.Straw~new(text); u=.AosPatch~new(b,patch)~update
call check u~items=4 & u[1]=="./ CHANGE NAME=THING","one line for IEBUPDTE and three cards"
call check u[2]~substr(73)=="T0001333" & u[3]~substr(73)=="T0001666" & u[2]~left(20)=="OLD      B     OURS ","our cards have numbers between the two"
call check u[4]~substr(73)=="T0002000" & u[4]~left(8)=="NEWNAME " & u[4]~substr(9,63)==m[2]~left(71)~substr(9),"the card of the system comes back with the new label and its own number"
call check b~jobs=1 & b~cards~toString("L"," ")~pos("DSN=MY.SOURCE(THING)")>0,"the member is read with one job"
call stops patch~~put("FINGERPRINT" copies("0",64),5),text,"patch: 0 cards of","a source that has changed stops the build"
two=text~changestr("//AOSPATCH-END",m[2]~left(72)"T0004000"n"//AOSPATCH-END"); patch[5]="FINGERPRINT" fp; call stops patch,two,"patch: 2 cards of","the card twice stops the build"
tight=text~changestr("T0001000","T0001998"); call stops patch,tight,"no room","no room for our cards stops the build"
call stops patch,"NOTHING"n,"did not come","a member that does not come stops the build"
call stops .array~of("LIBRARY A","MEMBER B"),text,"are needed","a patch without fingerprint is refused"
if bad=0 then say "PASS patch app"; exit bad
check: if \arg(1) then do; bad=bad+1; say "FAIL:" arg(2); end; return
stops: procedure expose bad; use arg patch,text,why,what; b=.Straw~new(text); signal on syntax name STOPPED; x=.AosPatch~new(b,patch)~update; bad=bad+1; say "FAIL:" what "(it went on)"; return
STOPPED: if condition("A")[1]~pos(why)=0 then do; bad=bad+1; say "FAIL:" what "(said:" condition("A")[1]")"; end; return
::class Straw
::method init; expose text jobs cards; use arg text; jobs=0; cards=.array~new
::method submit; expose text jobs cards; use arg name,cards; jobs=jobs+1; return text
::method note
::method jobs; expose jobs; return jobs
::method cards; expose cards; return cards
::method wrong; use arg why; raise syntax 93.900 array(why)
::requires "AosPatch.cls"
