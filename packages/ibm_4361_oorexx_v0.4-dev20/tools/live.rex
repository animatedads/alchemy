/* Keep a machine running by the clock on the wall, for people at its terminals.  rexx live.rex CONF FOLDER START [SAVE [MINUTES]]
   START is a unit to load from or a state file. A file SAVE.stop ends it; the machine is then saved in SAVE.
   Every MINUTES (5) it is saved as well; the snapshot before stays as SAVE.older.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir start keep minutes .; if minutes="" then minutes=5; if keep="" then keep="/tmp/s370.state"
c=.S370Configuration~read(conf)~in(dir); do a over c~advice; say "NOTE" a; end; m=c~build
if start~length>4 then .S370State~load(m,start,"changed"); else m~load(start~right(4,0)); m~cpu~paced=.true
do n over c~entries~allIndexes~sort; w=c~entries[n]["connect"]; if w\==.nil then if w~pos("tn3270:")=1 then say "display" n "at" w; end; say "running from instruction" m~cpu~ic"; create" keep".stop to end"
call SysFileDelete keep".stop"
last=time("F")
do forever
  why=m~run(500000,.stopper~new(keep".stop")); if why\="LIMIT" then leave
  if time("F")-last>=minutes*60000000 then do; t=time("F"); call snapshot m,keep; last=time("F"); say "snapshot at instruction" m~cpu~ic "took" format((last-t)/1000000,,1) "s"; end
end
call snapshot m,keep; m~close; say "stopped:" why m~cpu~reason", saved in" keep
::routine snapshot                                         /* the old one goes only when the new one is whole */
  use arg m,keep
  .S370State~save(m,keep".new"); if .stream~new(keep)~query("exists")\=="" then do; call SysFileDelete keep".older"; call SysFileMove keep,keep".older"; end
  call SysFileMove keep".new",keep
::class stopper
::method init; expose f; use arg f
::method done; expose f; return .stream~new(f)~query("exists")\==""
::requires "S370State.cls"
::requires "S370Configuration.cls"
