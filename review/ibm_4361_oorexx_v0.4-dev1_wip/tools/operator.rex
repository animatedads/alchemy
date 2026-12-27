/* From a state file, type commands at the console.  rexx operator.rex CONF FOLDER STATE LOG INSTRUCTIONS command / command ...
   The state afterwards goes to LOG.state.  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir file logf n commands
m=.S370Machine~new; m~configure(conf,dir); .S370State~load(m,file); d=m~channels~device("0009"); d~listener=.show~new(logf)
do while commands\=""
  parse var commands c "/" commands; c=c~strip; call out logf,"< "c; d~reply(c); m~channels~resume("0009",m~cpu); done=0
  do while done<n; k=m~cpu~ic; why=m~run(1000000); done=done+m~cpu~ic-k; if why\="LIMIT" then leave; end
end
.S370State~save(m,logf".state"); call out logf,"STOPPED" why m~cpu~reason "AT" m~cpu~ic
::routine out; use arg f,s; o=.stream~new(f); o~open("write append"); o~lineout(s); o~close
::class show
::method init; expose f; use arg f
::method line; expose f; use arg s; call out f,s~strip("T")
::requires "S370State.cls"
