/* S370Connections.cls - what stands at the other end of a device. Each has a scheme and is opened from  scheme:rest  in a configuration.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.
     operator:FILE     a console: log to a file, answers from a list, commands by say(text)
     panel:NAME        a display used by a program in this process, without any terminal protocol
     tn3270:PORT       a display for TN3270 clients; several displays may share a port; TERMINALTYPE@0C0 asks for one of them
     spool:FILE        a printer or punch to a file
     cards:FOLDER      a card reader: every *.jcl or *.txt put there is read once and renamed to .read
     deck:FILE,FILE    a card reader with these EBCDIC decks in it, one end of file after all of them
     tapes:FOLDER      a tape drive: mount(name) takes an AWSTAPE file from there */
::options digits 20
::class S370Connection public
::constant module_version "0.4-dev23"
::constant module_lastChanged "2026-12-28"
::attribute devices get
::attribute rest get
::method init; expose devices rest; use arg rest,options; devices=.array~new
::method attach; expose devices; use arg device; devices~append(device); device~connection=self
::method present; return .true
::method keep; return ""                                     /* what a state must have of this side, as a string */
::method resume
::method answers; return .false                            /* does the terminal answer queries itself? */
::method poll                                              /* called between stretches of work; answers whether something happened */
  return .false
::method sockets; return .array~new
::method close
::method hangUp                                            /* the machine has no power */

::class S370OperatorConnection public subclass S370Connection
::attribute lines get
::attribute listener
::method init
  expose file replies due lines
  use arg rest,options
  self~init:super(rest,options); file=rest; lines=.array~new; replies=.array~new; due=.queue~new; self~listener=.nil
  r=options["replies"]; if r\==.nil then do l over .stream~new(r)~arrayin; if l\="" & l~left(1)\="#" then replies~append(l); end
::method line
  expose file replies due lines
  use arg s
  s=s~strip("T"); lines~append(s); if self~listener\==.nil then self~listener~line(s)
  if file\="" then do; o=.stream~new(file); o~open("write append"); o~lineout(s); o~close; end
  do l over replies; parse var l id answer; if s~pos(id)>0 then do; answer=answer~strip; if answer="(enter)" then answer=""; due~queue(answer); end; end
::method say; expose due; use arg text; due~queue(text)
::method keep; expose due; o=""; do x over due; o=o||x~length||":"||x; end; return o
::method resume; expose due; use arg s; due~empty; do while s\==""; parse var s n ":" s; due~queue(s~left(n)); s=s~substr(n+1); end
::method poll                                              /* one line at a time, when the last one has been taken */
  expose due devices
  if due~items=0 then return .false
  d=self~devices[1]; if d~input~items>0 then return .false
  t=due~pull; if self~listener\==.nil then self~listener~line("<" t); d~type(t); return .true

::class S370PanelConnection public subclass S370Connection
::attribute on
::method init; use arg rest,options; self~init:super(rest,options); self~on=.false
::method present; return self~on
::method show
::method switchOn; self~on=.true; self~devices[1]~switchedOn
::method keep; return self~on
::method resume; use arg s; self~on=(s=1)
::method display; return self~devices[1]

::class S370SpoolConnection public subclass S370Connection
::method init; expose file pending; use arg rest,options; self~init:super(rest,options); file=rest; pending=""
::method line; expose pending; use arg s; s=s~strip("T"); if pending="" then pending=s; else if s\="" then pending=self~strike(pending,s)
::method strike private; use arg a,b; n=max(a~length,b~length); a=a~left(n); b=b~left(n); do i=1 to n; if b~subchar(i)\==" " then a=a~overlay(b~subchar(i),i); end; return a         /* printed over */
::method keep; expose pending; return pending
::method resume; expose pending; use arg pending
::method space; expose file pending; use arg n; if n=0 then return; self~put(pending); pending=""; do n-1; self~put(""); end
::method page; expose pending; if pending\="" then self~put(pending); pending=""; self~put("0c"x,1)
::method put private; expose file; use arg s,raw=0; o=.stream~new(file); o~open("write append"); if raw then o~charout(s); else o~lineout(s); o~close

::class S370CardsConnection public subclass S370Connection
::method poll
  d=self~devices[1]; some=.false
  do pattern over .array~of("*.jcl","*.txt")
    call SysFileTree self~rest"/"pattern,"f.","FO"
    do i=1 to f.0
      s=.stream~new(f.i); cards=.array~new; do l over s~arrayin; cards~append(.S370Text~toEbcdic(l)); end; s~close
      call SysFileMove f.i,f.i".read"; d~deck(cards); some=.true
    end
  end
  return some

::class S370DeckConnection public subclass S370Connection
::method attach
  use arg device
  self~attach:super(device); cards=.array~new
  do name over self~rest~makearray(","); f=.stream~new(name); if f~query("exists")=="" then raise syntax 40.900 array("no card deck" name); f~open("read binary"); s=f~charin(1,f~chars); f~close
    do i=1 to s~length by 80; cards~append(s~substr(i,80,"00"x)); end; end
  device~fill(cards)

::class S370TapesConnection public subclass S370Connection
::method mount; use arg name,protected=.false; self~devices[1]~mount(.S370Reel~new(self~rest"/"name,protected))

/* TN3270. The telnet framing is TelnetCodec and TelnetMachine of oorexx_terminal_machine (code: ChatGPT); this is the host's side */
::class S370TN3270Connection public subclass S370Connection
::method init
  expose listener clients
  use arg rest,options
  self~init:super(rest,options); clients=.array~new
  parse var rest host ":" port; if port="" then do; port=host; host="127.0.0.1"; end
  listener=.Socket~new; listener~setOption("SO_REUSEADDR",1); if listener~bind(.InetAddress~new(host,port))<0 then raise syntax 40.900 array("cannot listen on" rest)
  listener~listen(8)
::method sockets; expose listener clients; a=.array~of(listener); do c over clients; a~append(c~socket); end; return a
::method present; expose clients; use arg d; do c over clients; if c~device==d then return .true; end; return .false
::method show; expose clients; use arg d,bytes; do c over clients; if c~device==d then c~send(bytes); end
::method poll
  expose listener clients
  ready=.array~new; do s over self~sockets; ready~append(s); end
  if listener~select(ready,.array~new,.array~new,0)<1 then return .false
  do s over ready
    if s~string=listener~string then do; n=listener~accept; if n\==.nil then clients~append(.S370TN3270Client~new(n,self)); iterate; end
    do c over clients~copy; if c~socket~string\=s~string then iterate
      b=c~socket~recv(8192); if b==.nil | b=="" then do; c~gone; clients~removeItem(c); end; else c~feed(b)
    end
  end
  return .true
::method answers; return .true
::method free                                              /* a display for a new client: the one asked for, or the first one not in use */
  expose clients
  use arg wanted
  do d over self~devices; if wanted\="" then if d~number\=wanted~right(4,0) then iterate; if \self~present(d) then return d; end; return .nil
::method hangUp; expose clients; do c over clients; c~gone; end; clients~empty      /* the machine has no power: everybody is cut off, and may call again */
::method close; expose listener clients; do c over clients; c~socket~close; end; listener~close

::class S370TN3270Client public
::attribute socket get
::attribute device get
::attribute type get
::method init
  expose socket owner machine device type did
  use arg socket,owner
  device=.nil; type=""; did=.set~new; machine=.TelnetMachine~new(self); self~out("FFFD18"x)                             /* DO TERMINAL TYPE */
::method out private; expose socket; use arg b; do while b\==""; n=socket~send(b); if n<1 then return; b=b~substr(n+1); end
::method send; use arg record; self~out(.TelnetCodec~frameRecord(record))
::method negotiate                                         /* called by TelnetMachine; answers what to send */
  expose did type
  use arg command,option
  did~put(command||option)
  if command=="FB"x & option=="18"x then return .array~of("FFFA1801FFF0"x)               /* WILL TERMINAL TYPE: send it */
  if command=="FC"x & option=="18"x then return .array~of("FFFD18"x)
  self~begin; return .array~new
::method subnegotiate
  expose type
  use arg option,data
  if option=="18"x & data~left(1)=="00"x then do; type=data~substr(2)~translate; return .array~of("FFFD19FFFB19FFFD00FFFB00"x); end        /* end of record and binary, both ways */
  return .array~new
::method begin private
  expose did type device owner
  if device\==.nil | type="" then return
  do x over .array~of("FB19"x,"FD19"x,"FB00"x,"FD00"x); if \did~hasIndex(x) then return; end
  parse var type . "@" wanted; device=owner~free(wanted)
  if device==.nil then do; self~send("F5C3"x||"114040"x||"1DF0"x||.S370Text~toEbcdic("NO DISPLAY OF THIS MACHINE IS FREE")); return; end
  self~send("F5C3"x||"114040"x||"1DF0"x||.S370Text~toEbcdic("DISPLAY" device~number "IS CONNECTED")); device~switchedOn
::method feed
  expose machine device
  use arg b
  machine~feed(b); self~out(machine~drainOutbound)
  do e over machine~drainEvents; if e~eventType="RECORD" then if device\==.nil then device~entered(e~data); end
::method gone; expose device socket; device=.nil; socket~close
::requires "S370UnitRecord.cls"
::requires "S370Display.cls"
::requires "TelnetProtocol.cls"
::requires "socket.cls"
::requires "rxunixsys" LIBRARY
