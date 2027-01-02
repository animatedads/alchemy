/* AsmRun.cls - one run of a machine as a pure function: a request goes in, a recording comes out.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Made for a µMI, which holds one program at a time and has no files: this is the half that runs there.
 * AsmRecording.cls is the other half: it makes requests and reads recordings, and never runs a program.
 *
 * Request                                     Recording
 *   ASM_RUN 1                                   ASM_RECORDING 1
 *   LIMIT most-steps most-bytes                 I id address length line mnemonic text        an instruction, once
 *   FAULT step kind name value                  F id parent return sp line n {register value known}
 *   STATE                                       S id {module key old new}                     one step; id 0: a fault
 *   (ASM_MACHINE_STATE/1)                       N line step code message                      something noted
 *                                               END outcome steps value code address line message hint
 * module is C the CPU, E the environment, 1 2 3 4 a memory, D1 D2 a device.  A key and a value are texts: =word, #hex, or - for
 * nothing.  In a memory the key is a hex address and a value is hex data, then a dot and one digit for each byte,
 * 1 where it has a value.  Fault kinds: register, flip_bit, memory (name is an address, or MEMORY:address),
 * pin (an input pin of a device; value ? takes its value away). */
::requires "AsmState.cls"
::options digits 45

::routine asmRun public                    /* text -> text; also the entry in a µMI: args, job, step */
  use arg request,job="",step=""
  return .AsmRunner~new(request)~recording

::class AsmRunner public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::method init
  expose machine most room faults
  use arg request
  p=request~pos("0A"x||"STATE"||"0A"x)
  if request~left(10)\=="ASM_RUN 1"||"0A"x | p=0 then call fault "BAD_REQUEST","this is not ASM_RUN 1"
  faults=.array~new; most=0; room=0
  do l over request~substr(11,p-10)~makearray("0A"x)
    parse var l tag a b c d .
    select case tag
      when "LIMIT" then do; most=a; room=b; end
      when "FAULT" then faults~append(.array~of(a,b,textOf(c),d))
      when "" then nop
      otherwise call fault "BAD_REQUEST","the line" tag "is unknown"
    end
  end
  if \most~datatype("W") | \room~datatype("W") then call fault "BAD_REQUEST","LIMIT needs two numbers"
  machine=.AsmState~new~thaw(request~substr(p+7),.nil,.true)
  machine~tapeLimit=8                         /* each step is written out at once; its memory is needed for the next ones */
::method recording
  expose machine most room faults out known frames calls letters
  out=.mutablebuffer~new("ASM_RECORDING 1"||"0A"x,65536); known=.directory~new; frames=.identitytable~new; calls=0
  letters=.identitytable~new; letters[machine~cpu]="C"; letters[machine~environment]="E"; i=0
  do m over machine~memories; i=i+1; letters[m]=i; end
  i=0
  do d over machine~devices; i=i+1; letters[d]="D"i; end
  f=machine~cpu~at("FRAMES"); a=.array~new         /* the calls that are open at the start: 1 is the outermost */
  do while f\==.nil; a~append(f); f=f~parent; end
  do i=a~items to 1 by -1; calls=calls+1; frames[a[i]]=calls; end
  from=machine~steps; next=1; how="STEP_LIMIT"
  do while machine~steps-from<most
    if out~length>room then do; how="RECORD_FULL"; leave; end
    if next<=faults~items then if faults[next][1]<=machine~steps then do
      self~put(faults[next]); next=next+1
      self~write(machine~tapeAt(machine~steps))
      iterate
    end
    if machine~status\=="READY" then do; how=machine~status; leave; end
    if \machine~step then do
      if next<=faults~items then if faults[next][1]=machine~steps+1 then nop
      how=machine~status
      leave
    end
    self~write(machine~tapeAt(machine~steps))
    if machine~status\=="READY" then if next>faults~items then do; how=machine~status; leave; end
  end
  if how=="STEP_LIMIT" then if machine~status\=="READY" then how=machine~status
  do n over machine~notes; out~append("N" n~line n~step n~code textFor(n~message)||"0A"x); end
  v=.nil; r=.nil
  if how=="RETURNED" then v=machine~cpu~resultValue
  if how=="EXITED" then v=machine~environment~exitCode
  if how=="REFUSED" then r=machine~fault
  if r==.nil then t="- 0 0 - -"
  else t=r~code d2x(r~address) r~line textFor(r~message) textFor(r~hint)
  out~append("END" how machine~steps textFor(v) t||"0A"x)
  return out~string
::method put private                       /* a change by hand, as the bench asks for it */
  expose machine
  use arg f
  kind=f[2]; name=f[3]; v=f[4]
  if kind=="pin" then do
    do d over machine~devices
      if d~hasMethod("ISPLACE") then do; if d~isPlace(name~upper) then do; machine~poke(d,name,v); return; end; end
      else if d~hasMethod("PINNAMES") then if d~pinNames~hasItem(name) then do; machine~poke(d,name,v); return; end
    end
    call fault "BAD_REQUEST","there is no pin" name
  end
  if \v~datatype("W") then call fault "BAD_REQUEST","the value of a fault is a whole number, not" v
  if kind=="memory" then do
    m=machine~memory; a=name
    if name~pos(":")>0 then do; parse var name space ":" a; m=machine~memoryNamed(space); end
    if a~left(2)~upper=="0X" then if a~substr(3)~datatype("X") then a=x2d(a~substr(3))
    if m==.nil | \a~datatype("W") then call fault "BAD_REQUEST","there is no address" name
    if m~regionAt(a)==.nil | v<0 | v>255 then call fault "BAD_REQUEST","no byte can be put at" name
    machine~poke(m,a,d2c(v,1))
    return
  end
  p=machine~cpu~parseRegister(name)
  if p==.nil then call fault "BAD_REQUEST",name "is not a register"
  now=machine~cpu~register(p[1]); bits=8*machine~cpu~registerSize(p[1])
  select case kind
    when "register" then nop
    when "flip_bit" then do
      if v<0 | v>=bits then call fault "BAD_REQUEST","bits of" name "are 0 to" bits-1
      if now[2]~pos("0")>0 then call fault "BAD_REQUEST",name "has no full value at step" machine~steps", so there is no bit to flip"
      p2=2**v
      if now[1]%p2//2=1 then v=now[1]-p2
      else v=now[1]+p2
    end
    otherwise call fault "BAD_REQUEST","the fault" kind "is unknown"
  end
  machine~poke(machine~cpu,p[1],v)
::method write private
  expose out known letters
  use arg step
  i=step~instruction; id=0
  if i\==.nil then do
    k=i~address"."c2x(i~bytes)i~text
    id=known[k]
    if id==.nil then do
      id=known~items+1; known[k]=id
      out~append("I" id d2x(i~address) i~length step~line textFor(i~mnemonic) textFor(i~text)||"0A"x)
    end
  end
  c=step~changes; t=""
  do j=1 to c~items by 4
    m=letters[c[j]]; key=c[j+1]; a=c[j+2]; b=c[j+3]
    if m~datatype("W") & key~datatype("W") then t=t m d2x(key) bytesFor(a) bytesFor(b)
    else t=t m textFor(key) self~value(a) self~value(b)
  end
  out~append("S" id||t||"0A"x)
::method value private
  expose frames calls out
  use arg v
  if \v~isA(.AsmFrame) then return textFor(v)
  if frames[v]==.nil then do
    parent=0
    if v~parent\==.nil then parent=frames[v~parent]
    calls=calls+1; frames[v]=calls; t=""
    do s over v~saved; t=t textFor(s[1]) s[2] s[3]; end
    out~append("F" calls parent v~returnAddress v~sp v~line v~saved~items||t||"0A"x)
  end
  return "@"frames[v]
::routine textFor public
  use arg t
  if t==.nil then return "-"
  t=t~string
  if t\=="" then if t~verify(xrange("21"x,"7E"x))=0 then return "="t
  return "#"c2x(t)
::routine textOf public
  use arg t
  select case t~left(1)
    when "=" then return t~substr(2)
    when "#" then do
      if t~length=1 then return ""
      if \t~substr(2)~datatype("X") | t~length//2=0 then call fault "BAD_RECORD","a text is not hexadecimal"
      return x2c(t~substr(2))
    end
    when "-" then if t=="-" then return .nil
    otherwise nop
  end
  call fault "BAD_RECORD","a text starts with none of = # -"
::routine bytesFor private
  use arg raw
  n=raw~length%2
  return c2x(raw~left(n))"."raw~substr(n+1)
