/* AosDeck.cls - runs card decks: any JCL. A deck may hold several jobs; they run one after the other on the same system.
   The JOB statement of the deck gives the name only: the one of jobcard.txt is used, because the password is there.
   For each job there comes into the folder OUT:   DECK.JOBNAME.prt  the whole printout;   and DECK.codes  a line for each job, such as  PAYROLL COB=0000 LKED=0000 GO=0000
   Architecture: Tom Dyer; a deck command was asked for by the lane of the ooDialog Designer. Code: Claude (Opus 5.6), 29 December 2026. */
::class AosDeck public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::method init; expose build; use arg build
::method run                                               /* 0 when every job was run to its end; codes above 0 and abends are answers, not faults */
  expose build
  use arg out,files; if SysFileExists(out) \= 1 then call SysMkDir out; bad=0
  do f over files
    if f~left(1)\=="/" then do; h=value("AOS_HERE",,"ENVIRONMENT"); if h\=="" then f=h"/"f; end
    s=.stream~new(f); if s~query("exists")=="" then do; build~note("no such file:" f); bad=bad+1; iterate; end
    lines=s~arrayin; s~close; name=filespec("name",f); if name~pos(".")>1 then name=name~left(name~lastPos(".")-1); jobs=self~split(lines); codes=.array~new
    if jobs~items=0 then do; build~note(name": there is no JOB statement in it"); bad=bad+1; iterate; end
    do j over jobs; wide=0; do l over j[2]; if l~length>80 then wide=wide+1; end; if wide>0 then do; codes~append(j[1] "NOT-RUN" wide "line(s) longer than a card"); bad=bad+1; iterate; end
      text=build~submit(j[1],j[2],6000,"ANY"); self~keep(out"/"name"."j[1]".prt",text); c=self~codes(text); if c=="" then do; bad=bad+1; c="NOT-RUN JCL error"; end; codes~append(j[1] c); end
    self~keep(out"/"name".codes",codes~makestring("L","0a"x)"0a"x); do c over codes; build~note(name":" c); end
  end
  return bad>0
::method keep private; use arg path,text; o=.stream~new(path); o~open("write replace"); o~charout(text); o~close
::method split                                             /* an array of (name, cards after the JOB statement). Cards of DD DATA are data, whatever they look like */
  use arg lines; jobs=.array~new; cards=.nil; going=.false; ends=""
  do l over lines; l=l~strip("T","0d"x)~strip("T"); if ends\=="" then do; if cards\==.nil then cards~append(l); if l~left(2)==ends then ends=""; iterate; end
    if going then do; if l~left(3)=="//*" then iterate; if l~left(3)=="// " then do; going=self~more(l~substr(3)~strip~word(1)); iterate; end; going=.false; end
    parse var l "//" jn op rest; if l~left(2)=="//" & l~left(3)\=="//*" & op=="JOB" then do; cards=.array~new; jobs~append(.array~of(jn~left(8)~strip,cards)); going=self~more(self~operand(rest)); iterate; end
    if cards\==.nil then cards~append(l)
    if l~left(2)=="//" & op=="DD" & rest~strip~left(4)=="DATA" then do; ends="/*"; k=rest~pos("DLM="); if k>0 then ends=rest~substr(k+4)~strip("L","'")~left(2); end
  end; return jobs
::method more private; use arg o; return o~right(1)==","
::method operand private                                   /* up to the first blank that is not between quotes */
  use arg r; r=r~strip("L"); q=.false; do i=1 to r~length; c=r~substr(i,1); if c=="'" then q=\q; if c==" " & \q then return r~left(i-1); end; return r
::method codes; use arg text; r=.AosPl1~new(.nil)~codes(text); return r
::requires "AosPl1.cls"
