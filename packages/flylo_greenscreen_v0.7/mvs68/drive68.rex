/* Boot TK5 r6 on dev16 blocks, submit FLLOAD68 deck.
   Pattern: bits-test drive.rex, minus the gateway markers. */
numeric digits 20
parse arg conf logf deck
log=.logfile~new(logf)
c=.S370Configuration~read(conf); do a over c~advice; log~say("NOTE" a); end
m=c~build
d=m~connection("0009"); d~listener=.speaker~new(log)
m~load("0390"); log~say("LOADED 390")
call waitfor "IKT007I", 320
log~say("TCAS AT" m~cpu~ic)
log~say("SUBMIT FLLOAD68" deck "AT" m~cpu~ic)
x=.array~new; do l over .stream~new(deck)~arrayin; x~append(.S370Text~toEbcdic(l~left(80))); end
m~channels~device("000C")~deck(x)
call waitfor "$HASP395" "FLLOAD68", 900
call runmore 40
log~say("DONE FLLOAD68 AT" m~cpu~ic)
.S370State~save(m,logf".state")
log~say("ALLDONE AT" m~cpu~ic)
exit
waitfor: procedure expose m d log
  parse arg text, slices
  k0=d~lines~items
  do s=1 to slices
    why=m~run(1000000); m~poll
    do i=k0+1 to d~lines~items; if d~lines[i]~pos(text)>0 then return 1; end
    if why\="LIMIT" then do; log~say("STOP" why m~cpu~reason); return 0; end
  end
  log~say("TIMEOUT waiting" text "AT" m~cpu~ic); return 0
runmore: procedure expose m
  parse arg slices
  do s=1 to slices; m~run(1000000); m~poll; end; return
::class logfile
::method init; expose path; use arg path; call SysFileDelete path
::method say; expose path; use arg s; say s; o=.stream~new(path); o~open("write append"); o~lineout(s); o~close
::class speaker
::method init; expose log; use arg log
::method line; expose log; use arg s; log~say("0009|" s~strip("T"))
::requires "S370State.cls"
::requires "S370Configuration.cls"
