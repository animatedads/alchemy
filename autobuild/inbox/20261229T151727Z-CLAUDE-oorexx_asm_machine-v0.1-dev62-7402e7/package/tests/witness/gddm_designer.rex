/* gddm_designer.rex - CALL 'GDDM' from an RPG program, on the real graphics of the screen designer (Gddm400 on a 5292 of the Terminal Machine).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  Nothing of the screen designer is in this package: it is found on REXX_PATH.
 * The RPG program draws a line and waits for a key.  The same routines are then called directly, on a second work station.
 * The two pictures must be the same, pel for pel, and not empty; the key must come back to the program.
 * Use:  rexx tests/witness/gddm_designer.rex PLUGINS      PLUGINS: the folder plugins of oorexx_screen_designer.
 *       REXX_PATH needs src of this package and what integration.json of the screen designer names. */
parse arg plugins .
if plugins=="" then do; say "skipped: no folder of the screen designer's plugins was given"; exit 0; end
nl="0A"x
a=station(plugins); b=station(plugins)
t=d("","DS","","")sub("COLOR",1,4)sub("KIND",5,8)sub("KEY",9,12)sub("CNT",13,16)d("NAME","S","8","")d("X","S","7","2")d("Y","S","7","2")
t=t||call("FSINIT")e("EVAL","COLOR = 2")call("GSCOL","COLOR")e("EVAL","X = 0")e("EVAL","Y = 0")call("GSMOVE","X Y")e("EVAL","X = 100")e("EVAL","Y = 100")call("GSLINE","X Y")call("ASREAD","KIND KEY CNT")c("KIND","DSPLY","")c("KEY","DSPLY","")call("FSTERM")c("","SETON","","","    LR")
m=.AsmMachines~build("ibm-rpgle",t); m~environment~graphics=a[1]
how=m~run(90000); bad=0
if how\=="REFUSED" | \a[1]~waiting then do; bad=bad+1; say "DIFFERS: the program does not wait at ASREAD:" how; if m~fault\==.nil then say "  " m~fault~code m~fault~message; end
no=a[1]~answer("F3"); if no\=="" then do; bad=bad+1; say "DIFFERS: the key is not taken:" no; end
m~back; how=m~run(90000); o=""; do l over m~environment~output~makearray; o=o l~space; end
if how\=="RETURNED" | o~strip\=="DSPLY 1 DSPLY 3" then do; bad=bad+1; say "DIFFERS: the end of the program:" how o; if m~fault\==.nil then say "  " m~fault~code m~fault~message; end
g=b[1]; g~call("FSINIT"); g~call("GSCOL",.array~of(2)); g~call("GSMOVE",.array~of(0,0)); g~call("GSLINE",.array~of(100,100))
signal on syntax name waits
g~call("ASREAD",.array~of(0,0,0))
waits:
signal off syntax
lit=0; other=0
do y=0 to 287
  r1=a[2]~picture~row(y); r2=b[2]~picture~row(y); if r1\==r2 then other=other+1; lit=lit+r1~length-r1~countStr("0")
end
if other>0 then do; bad=bad+1; say "DIFFERS:" other "rows of the picture"; end
if lit=0 then do; bad=bad+1; say "DIFFERS: the picture is empty"; end
say "CALL 'GDDM' from RPG on the screen designer's Gddm400: FSINIT GSCOL GSMOVE GSLINE ASREAD FSTERM;" lit "pels lit, the same picture as direct calls give in" 288-other "of 288 rows; the key F3 came back as 1 and 3;" bad "differ"
exit bad>0

station: procedure
  use arg plugins
  machine=screenTerminal(plugins); if machine~isA(.String) then do; say machine "is not here"; exit 1; end
  model=machine~findClass("PresentationSpace5250")~new
  st=machine~findClass("Station5292")~new(machine~findClass("DataStream5250Machine")~new(model,machine~findClass("CodePage037")~new))
  return .array~of(.Gddm400~new(machine,st),st)
d: procedure; use arg n,kind,len,dec; return ("     D "n~left(15)" "kind~left(2))~left(32)||len~right(7)" "dec~right(2)||"0A"x
sub: procedure; use arg n,from,to; return ("     D  "n~left(14))~left(25)||from~right(7)||to~right(7)"B 0"||"0A"x
c: procedure; use arg f1,op,f2,res="",ind=""; return ("     C     "f1~left(14)||op~left(10)||f2~left(14)||res~left(14))~left(70)||ind||"0A"x
e: procedure; use arg op,ext; return "     C                   "op~left(10)||ext||"0A"x
call: procedure; use arg name,parms=""; t=e("EVAL","NAME = '"name"'")c("","CALL","'GDDM'")c("","PARM","","NAME"); do w over parms~makearray(" "); t=t||c("","PARM","",w); end; return t
::requires "AsmMachines.cls"
::requires "ScreenWorkstation.cls"
::requires "Gddm400.cls"
::requires "rxmath" LIBRARY
::options digits 45
