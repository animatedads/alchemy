/* AsmFrontEnd.cls - how a machine is shown to a person, and the debugger's commands.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "AsmMachineCore.cls"
::requires "AsmAssembler.cls"
::requires "AsmState.cls"
::requires "SocDevice.cls"
::options digits 45

::routine showFault public
  use arg f
  t="REFUSED" f~code
  if f~line>0 then t=t "on line" f~line
  say t
  if f~source\=="" then say "   " f~source
  say " " f~message
  if f~hint\=="" then say "  Hint:" f~hint

::class AsmView public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-26"
::method init
  expose machine cpu
  use arg machine
  cpu=machine~cpu
::method assemblyNotes
  expose machine
  do n over machine~program~notes
    say "Note, line" n~line":" n~message
  end
::method disassembly                       /* a program without source: its functions, as the chip reads them */
  expose machine cpu
  p=machine~program
  do s over p~segments; say "segment" d2x(s~base)"-"d2x(s~base+s~size-1) s~perm; end
  thumb=cpu~at("T")
  do f over p~functions
    a=f[2]; end_=a+f[3]
    if thumb\==.nil then do; cpu~set("T",a//2); a=a-a//2; end
    say; say f[1]":" f[3] "bytes"
    if f[3]=0 then say "    (the file does not say how long it is)"
    do while a<end_
      i=self~decoded(a)
      if i==.nil then do; say "  " d2x(a,8) "    (not an instruction this chip file publishes)"; leave; end
      say "  " d2x(a,8) c2x(i~bytes)~left(22) i~text
      a=a+max(1,i~length)
    end
  end
  if thumb\==.nil then cpu~set("T",thumb)
::method decoded private
  expose cpu
  use arg a
  signal on syntax
  return cpu~instructionAt(a)
syntax: return .nil
::method listing
  expose machine
  if machine~program~source~items=0 then do; self~disassembly; return; end
  digits=6
  if machine~cpu~registerSize(machine~cpu~stackPointer)=8 then digits=8
  wide=digits+5*(machine~memories~items>1)
  byLine=.directory~new
  do l over machine~program~listing; byLine[l~number]=l; end
  n=0
  do t over machine~program~source
    n=n+1; l=byLine[n]
    if l==.nil then do
      say copies(" ",wide+20) n~right(4) t
      iterate
    end
    if l~bytes~isA(.AsmReserve) then b="("l~length "reserved)"
    else b=c2x(l~bytes)
    a=d2x(l~address,digits)
    if l~space\=="" then a=l~space~left(digits)" "a~right(4)       /* a chip with several memories */
    say a b~left(18) n~right(4) t
    if b~length>18 then do i=19 to b~length by 18
      say copies(" ",wide) b~substr(i,18)
    end
  end
::method registerText                      /* hexadecimal, ? for a byte that was never set */
  expose cpu
  use arg r
  v=cpu~register(r); n=v[2]~length; h=d2x(v[1],2*n)
  do i=1 to n
    if v[2]~subchar(i)="0" then h=h~overlay("??",2*(n-i)+1)
  end
  return h
::method flagText
  expose cpu
  t=""
  do f over cpu~flagNames; t=t f"="cpu~at(f); end
  return t~strip
::method registers
  expose cpu machine
  t=""; w=2*cpu~registerSize(cpu~stackPointer)
  perLine=4
  if w=16 then perLine=2
  n=0
  if \cpu~hasMethod("PEOPLE") then do r over cpu~registerNames
    t=t r~left(3) self~registerText(r)" "; n=n+1
    if n//perLine=0 then do; say t; t=""; end
  end
  if t\="" then say t
  if cpu~hasMethod("PEOPLE") then do x over cpu~people; say " " x; end
  if cpu~hasMethod("VECTORNAMES") then do r over cpu~vectorNames
    if cpu~at("K."r)~pos("1")>0 then say " "r~left(6) self~registerText(r)
  end
  say " PC " machine~where(cpu~pc) " " self~flagText
/* the changes of one step, in words */
::method changesText
  expose cpu machine
  use arg step
  c=step~changes; seen=.directory~new; fresh=.directory~new; order=.array~new; devices=.array~new
  do i=1 to c~items by 4
    m=c[i]; k=c[i+1]
    if m==cpu then do
      if wordpos(k~left(2),"U. O.")>0 | k="TAINT" | k="HOLD" | k~left(5)="STACK" | k~left(5)="BITS " then iterate
      if k~left(2)="K." then if c[i+2]~pos("0")>0 then fresh[k~substr(3)]=1
      if k="PC" | k="FRAMES" | k~left(2)="K." then iterate
      if seen[k]==.nil then do; seen[k]=.array~of(c[i+2],c[i+3]); order~append(k); end
      else seen[k]~put(c[i+3],2)
    end
    else if m~isA(.AsmMemory) then do
      if \k~datatype("W") then iterate
      n=c[i+3]~length%2
      if n>64 then order~append("@"m~where(k)":" n "bytes")       /* a snap: too many to show; m X N shows them */
      else order~append("@"m~where(k)":" bytesText(c[i+2]) "->" bytesText(c[i+3]))
    end
    else if m~isA(.AsmDevice) then do                  /* its first old and last new value in this step */
      at=0
      do j=1 to devices~items; if devices[j][1]==m then if devices[j][2]==k then at=j; end
      if k=="BUS" | at=0 then devices~append(.array~of(m,k,c[i+2],c[i+3]))
      else devices[at][4]=c[i+3]
    end
    else if k="OUTPUT" then order~append("@prints" quoted(c[i+3]~substr(c[i+2]~length+1)))
    else if k="INPUT" then order~append("@reads" quoted(c[i+2]~left(c[i+2]~length-c[i+3]~length)))
  end
  do d over devices
    x=d[1]~changeText(d[2],d[3],d[4])
    if x\=="" then order~append("@"d[1]~label":" x)
  end
  t=""
  do k over order
    if k~left(1)="@" then x=k~substr(2)
    else do
      a=seen[k]
      if cpu~hasMethod("CHANGEWORDS") then do; x=cpu~changeWords(k,a[1],a[2]); if x\==.nil then do; if x\=="" & a[1]\==a[2] then do; if t\=="" then t=t", "; t=t||x; end; iterate; end; end
      if fresh[k]\==.nil & a[1]=0 then do            /* it had no value before */
        if a[2]~length>9 then x=k "? ->" "0x"d2x(a[2])
        else x=k "? ->" a[2]
      end
      else if a[1]==a[2] then iterate
      else if a[1]~length>9 | a[2]~length>9 then x=k "0x"d2x(a[1]) "->" "0x"d2x(a[2])
      else x=k a[1] "->" a[2]
    end
    if k~left(1)\="@" then if step~instruction\==.nil then if cpu~hasMethod("MEANING") then x=x||cpu~meaning(step~instruction,k,seen[k][2])
    if t\=="" then t=t", "
    t=t||x
  end
  return t
::method stepLine
  use arg step
  if step~instruction==.nil then what="(changed by hand)"
  else what=step~instruction~text
  n=""
  if step~line>0 then n=step~line
  t=(step~number~right(5) n~right(4)" " what~left(34) self~changesText(step))~strip("T")
  if step~turns>0 then t=t"   ["step~turns "turns of this loop in one snap; --virtcomm off shows each]"
  return t
::method statementLine                     /* the statement of the language before, CL for instance, that begins with this instruction; or "" */
  expose machine
  use arg step
  if step~line=0 | machine~cpu~class~id~upper\=="MICPU" then return ""
  t=machine~program~source[step~line]; if t==.nil then return ""
  p=t~lastPos("/*"); if p=0 | t~strip~right(2)\=="*/" then return ""
  t=t~substr(p+2)~strip; t=t~left(t~length-2)~strip; if \t~word(1)~datatype("W") then return ""
  return "---" t
::method nextLine                          /* the instruction about to run */
  expose cpu machine
  signal on syntax
  i=cpu~instructionAt(cpu~pc)
  l=machine~program~lineAt(cpu~pc)
  return "next" l~right(4)" " i~text
syntax:
  return "next: cannot be decoded at" machine~where(cpu~pc)
::method report
  expose machine cpu
  use arg how,limit
  o=machine~environment~output
  if o\=="" then do
    say "Output:"
    say o~changestr("0D0A"x,"0A"x)~strip("T","0A"x)
  end
  do n over machine~notes
    say "Note, line" n~line":" n~message
  end
  code=0
  select
    when how="REFUSED" then do
      call showFault machine~fault
      say "  After" machine~steps "good steps:"
      self~registers
      code=1
    end
    when how="STEP_LIMIT" then do
      say "STOPPED after" limit "instructions, at" machine~where(cpu~pc)", line" machine~program~lineAt(cpu~pc)". Is there an endless loop? --steps N allows more."
      code=1
    end
    when how="EXITED" then say "Exit code" machine~environment~exitCode "after" machine~steps "instructions."
    otherwise
      v=cpu~resultValue
      if cpu~hasMethod("RESULTS") then do
        say "Returned after" machine~steps "instructions."
        do x over cpu~results; say " " x; end
      end
      else if v==.nil then do
        o=cpu~at("O.RAX")
        if o==.nil then say "Returned without setting the result register, after" machine~steps "instructions."
        else say "Returned after" machine~steps "instructions, but the result was computed from" o", which never had a value."
      end
      else say "Returned" v "after" machine~steps "instructions."
  end
  if cpu~at("CYCLES")\==.nil then say cpu~at("CYCLES") "clock cycles."
  do m over machine~memories
    s=m~statistics
    if s\=="" then say (m~space s)~strip
  end
  do d over machine~devices
    say d~statistics
    if d~isA(.SocDevice) then do l over d~describe; say " " l; end
  end
  return code

::routine bytesText                        /* ?? for a byte without a value */
  use arg raw
  n=raw~length%2; t=""
  do i=1 to n
    if raw~subchar(n+i)="1" then t=t||c2x(raw~subchar(i))
    else t=t"??"
  end
  return t
::routine quoted
  use arg t
  p=xrange("20"x,"7E"x)
  if t~verify(p)=0 then return '"'t'"'
  return '"'t~translate(copies(".",32),xrange("00"x,"1F"x))'"'

::class AsmDebugger public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-24"
::method init
  expose machine view limit cpu breaks watches
  use arg machine,view,limit
  cpu=machine~cpu; breaks=.directory~new; watches=.array~new
  machine~stopsAt=breaks                     /* virtual commands: no loop is snapped across a breakpoint */
::method run
  expose machine view
  say "s step   b back   c continue   rc back to the last breakpoint   g N go to step N   h help   q quit"
  view~assemblyNotes
  say view~nextLine
  last="s"
  do forever
    call charout ,"asm> "
    if .stdin~lines=0 then leave
    l=.stdin~linein~strip
    if l="" then l=last
    last=l
    if wordpos(l~lower,"q quit exit")>0 then leave
    self~command(l)
  end
  return
::method command
  expose machine view limit cpu breaks watches
  use arg l
  parse var l c rest
  c=c~lower; rest=rest~strip
  signal on syntax
  select
    when c="s" | c="step" then do
      if rest="" then rest=1
      do rest
        if \self~oneForward then leave
        say view~stepLine(machine~tapeAt(machine~steps))
      end
      self~stand
    end
    when c="b" | c="back" then do
      if rest="" then rest=1
      do rest
        if machine~status\="REFUSED" then if machine~steps>=machine~oldestStep then say "undo" view~stepLine(machine~tapeAt(machine~steps))
        if \machine~back then do; say "This is the beginning of the tape."; leave; end
      end
      self~stand
    end
    when c="c" | c="continue" then do
      do limit
        w=self~watched
        if \self~oneForward then leave
        if self~hit(w) then leave
      end
      self~stand
    end
    when c="rc" | c="reverse" then do
      do forever
        w=self~watched
        if \machine~back then do; say "This is the beginning of the tape."; leave; end
        if self~hit(w) then leave
      end
      self~stand
    end
    when c="g" | c="go" then do
      if \machine~goTo(rest) then say "The tape holds steps" machine~oldestStep-1 "to" machine~recordedSteps"."
      self~stand
    end
    when c="r" | c="regs" then view~registers
    when c="l" | c="list" then self~around
    when c="k" | c="calls" then self~calls
    when c="break" then do
      a=self~target(rest)
      breaks[a]=rest
      say "Breakpoint at" machine~where(a)"."
    end
    when c="clear" then do; breaks~empty; watches~empty; machine~watched=.false; say "No breakpoints, no watches."; end
    when c="watch" then do
      watches~append(rest); self~watched; machine~watched=.true     /* virtual commands: a watch wants every change, so no loop is snapped */
      say "Will stop when" rest "changes, in either direction."
    end
    when c="why" then self~why(rest)
    when c="m" | c="mem" then do
      parse var rest a n
      if machine~memoryNamed(a~upper)\==.nil then do      /* m XDATA 0x100 16 */
        parse var n x n
        self~dump(machine~memoryNamed(a~upper),self~target(x),n)
      end
      else self~dump(self~memoryOf(a),self~target(a),n)
    end
    when c="set" then do
      parse var rest r v
      p=cpu~parseRegister(r~strip("T","="))
      v=v~strip("L","=")~strip
      if p==.nil then say r "is not a register."
      else do
        if cpu~hasMethod("VALUEFROM") then v=cpu~valueFrom(v); else v=self~plain(v)
        machine~poke(cpu,p[1],v)
        say view~stepLine(machine~tapeAt(machine~steps))
      end
    end
    when c="pin" then do
      parse var rest r v; r=r~strip("T","="); v=v~strip("L","=")~strip
      if machine~devices~items=0 then call fault "BAD_COMMAND","there is no device"
      wire=.false; do x over machine~devices; if x~hasMethod("ISPLACE") then if x~isPlace(r~upper) & \x~isPin(r~upper) then wire=.true; end
      if v\=="?" & v~upper~right(2)\=="MV" & \wire then v=self~plain(v)
      d=machine~devices[1]
      do x over machine~devices; if x~hasMethod("ISPLACE") then do; if x~isPlace(r~upper) then d=x; end; else if x~pinNames~hasItem(r) then d=x; end
      machine~poke(d,r,v)
      say view~stepLine(machine~tapeAt(machine~steps))
    end
    when c="fpga" | c="devices" | c="io" then do
      if machine~devices~items=0 then say "There is no device."
      do d over machine~devices
        w=machine~windowOf(d); say (d~moduleName "at" w[1]~space)~strip "0x"d2x(w[2]~base)"-0x"d2x(w[2]~top-1)copies("," d~at("CLOCKS") "clocks",d~at("CLOCKS")\==.nil)
        do kind over .array~of("REGISTERNAMES register","PINNAMES pin","OUTPUTNAMES output")
          parse var kind m what
          if d~hasMethod(m) then do n over d~send(m)
            v=d~named(n); if m=="REGISTERNAMES" then if d~isA(.SocDevice) then v="0x"d2x(v,2*d~width)
            say " " what~left(8) n~left(24) v
          end
        end
        if d~isA(.SocDevice) then do l over d~describe; say " " l; end
        if d~at("BUS")\==.nil then say "  last transfer:" d~at("BUS")
      end
    end
    when c="isa" then do x over cpu~instructionSet~describe(rest~upper); say x; end
    when c="freeze" then do
      f=.AsmState~new~freeze(machine)~save(rest)
      say "Frozen at step" machine~steps "in" rest", SHA-256" f~digest
    end
    when c="refusal" then do
      f=machine~lastRefusal
      if f==.nil then say "Nothing was refused."
      else do; call showFault f; say "  At step" f~step", address" machine~where(f~address)"."; end
    end
    when c="out" then say machine~environment~output
    when c="h" | c="help" then self~help
    otherwise say "Unknown command" c". h shows the commands."
  end
  return
syntax:
  f=faultFrom(condition("O"))
  say f~message
::method help
  do t over .array~of("s [N]        one instruction, or N, forward","b [N]        back; nothing is recomputed, the tape is undone","c            forward to a breakpoint, a change of a watch, a refusal or the end","rc           the same, backwards","g N          to step N, in either direction","break X      stop at a line number or label","watch X      stop when a register, flag or label changes","clear        forget breakpoints and watches","why X        which instruction last set a register, flag or label","r            registers; ?? is a byte that was never set","pin N V      put an input pin of the chip or the FPGA to V, or to ?, or 2500mV; the future starts afresh from here","io           registers, pins and outputs of the chip or the FPGA; why and watch take their names too","m X [N]      N bytes of memory at a label, register or address; m XDATA X [N] in a named memory","k            who called whom","l            the source around the next instruction","set R V      change a register; the future starts afresh from here","out          what was printed so far","refusal      the last refusal, also after going back","freeze FILE  keep the machine as it stands; asm.rex debug FILE goes on from there","isa NAME     the published entry of an instruction","q            quit")
    say t
  end
::method oneForward private                /* from the tape where it exists, else by executing */
  expose machine view
  if machine~forward then return .true
  if machine~status="RETURNED" | machine~status="EXITED" then do
    say "The program has ended. b goes back."
    return .false
  end
  return machine~step
::method stand private
  expose machine view cpu
  select
    when machine~status="REFUSED" then do
      call showFault machine~fault
      say "  Nothing of this instruction was carried out. b goes back."
    end
    when machine~status="RETURNED" then if cpu~resultValue==.nil then say "Returned."; else say "Returned" cpu~resultValue"."
    when machine~status="EXITED" then say "Exit code" machine~environment~exitCode"."
    otherwise say view~nextLine
  end
::method hit private
  expose breaks machine cpu watches
  use arg before
  if machine~status\="READY" then return .true
  if breaks~hasIndex(cpu~pc) then do
    say "Breakpoint at step" machine~steps"."
    return .true
  end
  now=self~watched
  do i=1 to now~items
    if now[i]\==before[i] then do
      say watches[i] "changed from" before[i] "to" now[i] "around step" machine~steps"."
      return .true
    end
  end
  return .false
::method watched private
  expose watches cpu machine view
  a=.array~new
  do w over watches
    p=cpu~parseRegister(w)
    if p\==.nil then a~append(view~registerText(p[1]))
    else if cpu~flagNames~hasItem(w~upper) then a~append(cpu~at(w~upper))
    else if self~deviceWith(w)\==.nil then a~append(self~deviceWith(w)~named(w))
    else do
      n=cpu~registerSize(cpu~stackPointer)
      a~append(bytesText(self~memoryOf(w)~peek(self~target(w),n)))
    end
  end
  return a
::method plain private
  use arg v
  if v~left(2)~upper="0X" then return x2d(v~substr(3))
  if v~left(1)="$" then return x2d(v~substr(2))
  if v~right(1)~upper="H" then if v~left(v~length-1)~datatype("X") then return x2d(v~left(v~length-1))
  if \v~datatype("W") then call fault "BAD_COMMAND",v "is not a number"
  return v
::method memoryOf private                  /* the memory a label is in */
  expose machine
  use arg t
  s=machine~program~spaces[self~spelled(t)]
  if s==.nil then return machine~memory
  return machine~memoryNamed(s)
::method spelled private                   /* labels of some assemblers have no case */
  expose machine
  use arg t
  if machine~program~symbols[t]==.nil then if machine~program~symbols[t~upper]\==.nil then return t~upper
  return t
::method target private                    /* line number, label, register or address */
  expose machine cpu
  use arg t
  s=machine~program~symbols; n=self~spelled(t)
  if s[n]\==.nil then return s[n]
  p=cpu~parseRegister(t)
  if p\==.nil then return cpu~at(p[1])
  if t~datatype("W") then do
    a=machine~program~addressOfLine(t)
    if a==.nil then call fault "BAD_COMMAND","there is no instruction on line" t
    return a
  end
  return self~plain(t)
::method deviceWith private                /* the device that has a register, pin or output of that name */
  expose machine
  use arg name
  if machine~program~spaces[self~spelled(name)]\==.nil then return .nil
  do d over machine~devices; if d~named(name)\==.nil then return d; end
  return .nil
::method why private
  expose machine cpu view
  use arg x
  p=cpu~parseRegister(x)
  if p\==.nil then do
    p=cpu~placeOf(p[1])
    s=machine~lastChange(p[1],p[2])
  end
  else if cpu~flagNames~hasItem(x~upper) then s=machine~lastChange(cpu,x~upper)
  else if self~deviceWith(x)\==.nil then s=machine~lastChange(self~deviceWith(x),x)
  else s=machine~lastChange(self~memoryOf(x),self~target(x))
  if s==.nil then say x "has not been changed on this tape."
  else say view~stepLine(s)
::method dump private
  expose machine
  use arg memory,a,n
  if n="" then n=64
  if memory~space\=="" then say memory~space
  do i=0 to n-1 by 16
    c=min(16,n-i); d=memory~peek(a+i,c); h=""; t=""
    do j=1 to c
      if d~subchar(c+j)="1" then do
        h=h c2x(d~subchar(j)); b=d~subchar(j)
        if b<<" " | b>>"~" then b="."
        t=t||b
      end
      else do; h=h "??"; t=t" "; end
    end
    say d2x(a+i,8) h~left(48) t
  end
::method calls private
  expose machine cpu
  f=cpu~at("FRAMES")
  if f==.nil then say "Not inside a call."
  do while f\==.nil
    if f~line=0 then say "called from outside"
    else say "called on line" f~line", returns to" machine~where(f~returnAddress)
    f=f~parent
  end
::method around private
  expose machine cpu
  n=machine~program~lineAt(cpu~pc); s=machine~program~source
  do i=max(1,n-4) to min(s~items,n+5)
    m=" "
    if i=n then m=">"
    say m i~right(4) s[i]
  end
