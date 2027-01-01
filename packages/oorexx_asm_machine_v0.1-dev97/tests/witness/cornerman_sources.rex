/* cornerman_sources.rex - the sources that real models wrote in the Cornerman trial of 27 December 2026, run through this package.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).  The sources are in oorexx_cornerman_rpg_sources (Claude (Opus 5.6) made the package;
 * Haiku 5.5 and Sonnet 5.6 wrote the sources).  They are read from there and are not part of this package.
 *   rexx tests/witness/cornerman_sources.rex DIRECTORY [expected-file]
 * For each source one line: its name, then MADE and how the run went (ENDED, REFUSED code, RUNNING after the limit of steps), or REFUSED with
 * the code and the message.  A program that is RUNNING at the limit is the fault to look for: it was made and does not end.
 * With an expected file (lines "name result") the tool says which lines differ and ends with 1 when one does. */
parse arg dir want .
if dir=="" then do; say "usage: rexx tests/witness/cornerman_sources.rex DIRECTORY [expected-file]"; exit 2; end
nl="0A"x; given=""
do f over .array~of("CUSTOMER","ITEM","ORDERS"); given=given"/* CRTPF:" f "*/"nl||textOf(dir"/given/"f".pf"); end
names=.array~new; address system "ls" dir"/sources" with output using (names)
screens=.directory~new; made=0; refused=0; running=0; lines=.array~new
do n over names~sort
  parse var n number "_" rest; k=rest~lastPos("_"); run=rest~left(k-1); parse value rest~substr(k+1) with name "." type; text=textOf(dir"/sources/"n)
  if type=="dspf" then do
    screens[run]=.array~of(name,text); r=dds(name,text); lines~append(n~left(36) r); say n~left(36) r; iterate
  end
  if type\=="rpgle" then do; lines~append(n~left(36) "SKIPPED"); iterate; end
  all=text; if all~right(1)\==nl then all=all||nl; all=all||given
  if screens[run]\==.nil then all=all"/* CRTDSPF:" screens[run][1] "*/"nl||screens[run][2]
  r=program(all); if r~word(1)=="MADE" then made=made+1; else refused=refused+1; if r~word(2)=="RUNNING" then running=running+1
  lines~append(n~left(36) r); say n~left(36) r
end
say made "made," refused "refused;" running "made and still running after the limit of steps"
if want\=="" then do
  bad=0; e=.directory~new; s=.stream~new(want); do while s~lines>0; l=s~linein; if l\="" then e[l~word(1)]=l~subword(2)~strip; end; s~close
  do l over lines; k=l~word(1); x=e[k]; if x==.nil then iterate; got=l~subword(2)~strip; if got~left(x~length)\==x then do; bad=bad+1; say "DIFFERS" k": expected" x", got" got; end; end
  say e~items "expected," bad "differ"; exit bad>0
end
exit 0
dds: procedure
  use arg name,text
  signal on syntax name ddsRefused
  d=.DdsDisplay~new(name,text~makearray); return "MADE"
ddsRefused: f=faultFrom(condition("O")); return "REFUSED" f~code "line" f~line":" f~message
program: procedure
  use arg text
  signal on syntax name notMade
  m=.AsmMachines~build("ibm-rpgle",text)
  signal on syntax name broke
  m~run(200000)
  if m~fault\==.nil then return "MADE REFUSED" m~fault~code m~fault~message~left(110)
  if m~status=="RETURNED" | m~status=="HALTED" | m~status=="ENDED" then return "MADE ENDED"
  return "MADE RUNNING after" m~steps "steps (" m~status ")"
notMade: f=faultFrom(condition("O")); return "REFUSED" f~code "line" f~line":" f~message
broke: return "MADE BROKE" condition("O")~message
textOf: procedure; use arg n; s=.stream~new(n); s~open("read"); t=s~charin(1,s~chars); s~close; return t~changestr("0D"x,"")
::requires "AsmMachines.cls"
::requires "IbmDds.cls"
