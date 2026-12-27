/* From a state file, type commands at the console;  jcl FILE  puts a deck into the card reader 000C,
   wait TEXT  runs until the console says so (at most 100 times INSTRUCTIONS).  rexx operator.rex CONF FOLDER STATE LOG INSTRUCTIONS command / command ...
   The state afterwards goes to LOG.state.  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg conf dir file logf n commands
m=.S370Configuration~read(conf)~in(dir)~offline~build; .S370State~load(m,file,"changed"); d=m~connection("0009"); d~listener=.show~new(logf)
do while commands\=""
  parse var commands c "/" commands; c=c~strip; if c~word(1)="jcl" then do; x=.array~new; do l over .stream~new(c~word(2))~arrayin; x~append(.S370Text~toEbcdic(l)); end; m~channels~device("000C")~deck(x); end; else if c~word(1)\="wait" then d~say(c); done=0; most=n; if c~word(1)="wait" then most=100*n; k0=d~lines~items; text=c~subword(2)
  do while done<most; k=m~cpu~ic; why=m~run(1000000); done=done+m~cpu~ic-k; if why\="LIMIT" then leave; if c~word(1)="wait" then do; heard=0; do i=k0+1 to d~lines~items; if d~lines[i]~pos(text)>0 then heard=1; end; if heard then leave; end; end
end
.S370State~save(m,logf".state"); call out logf,"STOPPED" why m~cpu~reason "AT" m~cpu~ic
::routine out; use arg f,s; o=.stream~new(f); o~open("write append"); o~lineout(s); o~close
::class show
::method init; expose f; use arg f
::method line; expose f; use arg s; call out f,s~strip("T")
::requires "S370State.cls"
::requires "S370Configuration.cls"
