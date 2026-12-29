/* Do a piece of work on a machine; what was done before the same way is jumped.   rexx timeline.rex CONF FOLDER START DATABASE SCRIPT
   START is a unit to load from or a state file. SCRIPT has one thing a line; lines beginning with # are remarks:
     run 5000000           go on for so many instructions
     until TEXT            go on until a console says it, at most 400 million instructions
     say D A,L             the operator types it
     deck 000C FILE        cards into a reader
     on 01C0               switch a panel on;   type 01C0 TEXT;   press 01C0 ENTER
     screen 01C0           show the panel;      picture 01C0 FILE.svg
     save FILE             the machine as a state file
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start db script .; t0=time("F")
x=.S370Timeline~new(.S370Configuration~read(conf)~in(dir),start,db); l=.speaker~new; x~listener=l; m=x~machine; say stamp() "ready at instruction" m~cpu~ic
do line over .stream~new(script)~arrayin
  line=line~strip; if line="" | line~left(1)="#" then iterate; parse var line what rest; parse var rest unit text; i=m~cpu~ic; j=x~jumped; t=time("F"); why=""
  select case what
    when "run" then why=x~run(rest)
    when "until" then do; l~wanted=rest; l~seen=.false; do 200 until l~seen; why=x~run(2000000); if why\="LIMIT" then leave; end; if \l~seen then do; say "NOT SAID:" rest why; exit 1; end; end
    when "say" then x~say(rest)
    when "deck" then do; a=.array~new; do c over .stream~new(text)~arrayin; a~append(.S370Text~toEbcdic(c)); end; x~deck(unit,a); end
    when "on" then x~switchOn(unit); when "type" then x~type(unit,text); when "press" then x~press(unit,text)
    when "screen" then do c over m~channels~device(unit)~panel~rows; say "|"c; end
    when "picture" then do; call SysFileDelete text; call charout text,.S370PanelPicture~svg(m~channels~device(unit)~panel); call charout text; end
    when "save" then .S370State~save(m,rest)
    otherwise say "not understood:" line; exit 1
  end
  if wordpos(what,"run until")>0 then say stamp() line":" m~cpu~ic-i "instructions," x~jumped-j "of them jumped," format((time("F")-t)/1000000,,2) "s" why
end
say stamp() "all:" x~stepped "stepped," x~jumped "jumped," format((time("F")-t0)/1000000,,1) "s"; x~close; exit 0
stamp: return time()
::options digits 20
::class speaker
::attribute wanted
::attribute seen
::method init; self~wanted=""; self~seen=.true
::method line; use arg s; say "   " s~strip("T"); if self~wanted\="" then if s~pos(self~wanted)>0 then self~seen=.true
::requires "S370Timeline.cls"
