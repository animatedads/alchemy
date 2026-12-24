/* ucsim_8051.rex COUNT_PER_FORM SEED [FOLDER] - every 8051 form with random operands, run here, taken back,
 * and compared with uCsim (s51): registers, flags, all of IRAM, the SFRs, the XDATA byte, PC and cycles.
 * Without s51 it only checks that everything comes back.   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg per seed folder .
.local~rndState=seed; line="start"
signal on syntax name trouble
if folder="" then folder="."
chip="mcs51"; cpu=.AsmMachines~newCpu(chip); asm=.AsmMachines~newAssembler(cpu); cpu~checkAbi=.false
mem=.AsmMachines~newMemories(cpu); p=.AsmProgram~new
p~segments~append(.AsmSegment~new(0,65536,"rx","code",copies("00"x,65536),copies("1",65536),"CODE"))
m=.AsmMachine~new(cpu,mem,.AsmMachines~newEnvironment(cpu))~load(p)
code=mem[1]; iram=mem[2]; sfr=mem[3]; xdata=mem[4]; xdata~map(0,65536,"rw","external memory")
script=.stream~new(folder"/s51.cmd"); script~open("write replace"); want=.array~new; lines=.array~new
back=0; refused=0
do ins over cpu~instructionSet~instructions
  if ins~mnemonic="RETI" then iterate
  do f over ins~forms
    do per
      a=rnd(1,30)*2048+rnd(0,2040); r0=rnd(0,255); r1=rnd(0,255)
      line=text8051(ins~mnemonic,f,a)
      do l over asm~assemble(.array~of(" org" a," "line))~listing; if l~isCode then bytes=l~bytes; end
      /* the same beginning on both sides */
      ram=.mutablebuffer~new
      do 256; ram~append(d2c(rnd(0,255))); end
      bank=rnd(0,3); ram~overlay(d2c(r0)d2c(r1),bank*8+1); ram=ram~string
      iram~change(0,ram||copies("1",256))
      acc=pick8(); b=pick8(); dptr=rnd(256,65535); sp=rnd(32,250); psw=rnd(0,31)*8
      psw=psw//8+psw%32*32+bank*8+2*rnd(0,1)+4*rnd(0,1)
      cpu~setRegister("B",b); cpu~setRegister("DPTR",dptr); cpu~setRegister("SP",sp)
      do i=1 to 8; cpu~set("CY AC F0 RS1 RS0 OV F1 P"~word(i),x2b(d2x(psw,2))~subchar(i)); end
      cpu~setRegister("A",acc)
      ports=""
      do q over .array~of(128,144,160,176); v=rnd(0,255); ports=ports v; sfr~change(q,d2c(v)"1"); end
      if line~word(1)="MOVC" then do
        t=(acc+dptr)//65536
        if line~pos("PC")>0 then t=(acc+a+1)//65536
        if t\=a then do; v=rnd(0,255); code~change(t,d2c(v)"1"); script~lineout("set mem rom" t v); end
      end
      code~poke(a,bytes)
      do t over .array~of(dptr,ports~word(3)*256+r0,ports~word(3)*256+r1)
        v=rnd(0,255); xdata~change(t,d2c(v)"1"); script~lineout("set mem xram" t v)
      end
      script~lineout("set mem rom" a list(bytes))
      do i=0 to 3; script~lineout("set mem iram" i*64 list(ram~substr(i*64+1,64))); end
      script~lineout("set mem sfr 224" acc); script~lineout("set mem sfr 240" b); script~lineout("set mem sfr 129" sp dptr//256 dptr%256)
      do i=1 to 4; script~lineout("set mem sfr" 112+16*i ports~word(i)); end
      script~lineout("set mem sfr 208" cpuPsw(cpu)); script~lineout("pc" a)
      cpu~set("PC",a); cpu~set("CYCLES",0); cpu~set("FRAMES",.nil)
      before=state(cpu,iram,sfr); m~step
      if m~status="REFUSED" then do
        refused=refused+1
        if m~fault~code\="STACK_OVERFLOW" & m~fault~code\="ENDLESS_LOOP" then say "UNEXPECTED" line m~fault~string
        script~lineout("? CASE -"); want~append("-"); lines~append(line)
      end
      else do
        lines~append(line "| A="d2x(acc) "B="d2x(b) "PSW="d2x(psw) "SP="d2x(sp) "DPTR="d2x(dptr) "R0="d2x(r0) "R1="d2x(r1))
        w=.directory~new; w["pc"]=cpu~pc; w["iram"]=c2x(iram~peek(0,256)~left(256)); w["cycles"]=cpu~at("CYCLES")
        do s over .array~of(128,129,130,131,144,160,176,208,224,240); w["s"s]=d2x(sfrValue(cpu,sfr,s),2); end
        do i=1 to 3; t=.array~of(dptr,ports~word(3)*256+r0,ports~word(3)*256+r1)[i]; w["x"i]=c2x(xdata~peek(t,1)~left(1)); end
        w["undefined"]=(cpu~at("K.A")="0")
        want~append(w)
        script~lineout("step"); script~lineout("dump iram 0 255"); script~lineout("dump sfr 128 255")
        do t over .array~of(dptr,ports~word(3)*256+r0,ports~word(3)*256+r1); script~lineout("dump xram" t t); end
        script~lineout("pc")
      end
      m~back
      if state(cpu,iram,sfr)\==before then do; back=back+1; say "NOT BACK:" line; end
    end
  end
end
script~lineout("quit"); script~close
say want~items "8051 instructions run and taken back;" back "did not come back exactly;" refused "refused"
address system "command -v s51 >/dev/null"
if rc\=0 then do; say "no uCsim here (Debian: sdcc-ucsim), so there is no witness"; exit back>0; end
address system "s51 -b -t 8052 -C" folder"/s51.cmd </dev/null >" folder"/s51.out 2>&1"
o=.stream~new(folder"/s51.out"); o~open("read"); n=0; bad=0; ticks=0; parity=0; space=""; got=.nil; cyc=0
do while o~lines>0
  t=o~linein; w=t~word(1)
  if t~pos(") stepped")>0 then do
    parse var t "Stop at 0x" pc ":" . ") stepped" x "ticks"
    n=n+1
    do while want[n]=="-"; n=n+1; end
    got=.directory~new; got["cycles"]=x/12; got["pc"]=x2d(pc); ram=""; x=0; ready=.false
    iterate
  end
  if got==.nil then iterate
  if \ready then do; ready=(w=="F"); iterate; end
  if w~left(2)\="0x" then iterate
  at=x2d(w~substr(3))
  h=t~substr(27,24)~space(0)~upper
  select
    when t~word(2)~right(1)=":" then got["s"at]=t~word(4)~substr(3)~upper
    when w~length=6 then do; x=x+1; got["x"||x]=h~left(2); end
    when ram~length<512 then ram=ram||h
    otherwise do i=1 to h~length%2; got["s"at+i-1]=h~substr(2*i-1,2); end
  end
  if x<3 then iterate                           /* the third XDATA byte completes the case */
  d=""; e=want[n]
  do k over e~allIndexes
    if k="undefined" then iterate
    if e["undefined"] & (k="s224" | k="s240" | k="s208") then iterate
    if k="iram" then do
      if ram\==e[k] then do i=0 to 255
        if ram~substr(2*i+1,2)\==e[k]~substr(2*i+1,2) then d=d "iram" d2x(i)":" e[k]~substr(2*i+1,2) "uCsim" ram~substr(2*i+1,2)";"
      end
    end
    else if k="s208" & got[k]\==e[k] & bitxor(x2c(got[k]),x2c(e[k]))=="01"x & lines[n]~pos("208")>0 then parity=parity+1
    else if got[k]\==e[k] then if \(k="cycles" & got[k]=e[k]) then d=d k":" e[k] "uCsim" got[k]";"
  end
  ticks=ticks+1; got=.nil
  if d\=="" then do; bad=bad+1; if bad<=30 then say lines[n]":"||d~left(150); end
end
say ticks "of them compared with uCsim," bad "differences;" parity "times uCsim let the program write P, which the manual ties to A"
exit (back>0 | bad>0 | ticks\=want~items-refused)
trouble:
  f=faultFrom(condition("O")); say "TROUBLE" line":" f~string f~hint sigl
  exit 2
list: procedure
  use arg s
  t=""
  do i=1 to s~length; t=t c2d(s~subchar(i)); end
  return t~strip
sfrValue: procedure
  use arg cpu,sfr,s
  select case s
    when 208 then return cpuPsw(cpu)
    when 224 then return cpu~at("A")
    when 240 then return cpu~at("B")
    when 129 then return cpu~at("SP")
    when 130 then return cpu~at("DPTR")//256
    when 131 then return cpu~at("DPTR")%256
    otherwise return c2d(sfr~peek(s,1)~left(1))
  end
cpuPsw: procedure
  use arg cpu
  v=0
  do f over "CY AC F0 RS1 RS0 OV F1 P"~makearray(" ")
    x=cpu~at(f); if x="?" then x=0
    v=v*2+x
  end
  return v
state: procedure
  use arg cpu,iram,sfr
  t=cpu~pc cpu~at("A") cpu~at("B") cpu~at("DPTR") cpu~at("SP") cpu~at("CYCLES") cpuPsw(cpu)
  return t iram~peek(0,256) sfr~peek(128,1) sfr~peek(144,1) sfr~peek(160,1) sfr~peek(176,1)
::requires "AsmMachines.cls"
::options digits 45
::routine rnd
  use arg low,high
  .local~rndState=(.local~rndState*25214903917+11)//281474976710656
  return low+.local~rndState%65536//(high-low+1)
::routine pick8
  if rnd(1,3)=1 then return "0 1 127 128 255 153 154 15 16"~word(rnd(1,9))
  return rnd(0,255)
::routine text8051
  use arg m,f,at
  t=""; safe="224 240 208 130 131 128 144 160 176 129"; n=f~encoding~words-1
  do o over f~operands
    select case o
      when "Rn" then x="R"||rnd(0,7)
      when "@Ri" then x="@R"||rnd(0,1)
      when "#data" then x="#"rnd(0,255)
      when "#data16" then x="#"rnd(0,65535)
      when "direct" then do
        x=rnd(0,127)
        if rnd(1,2)=1 then x=safe~word(rnd(1,10))
      end
      when "bit", "/bit" then do
        x=rnd(0,127)
        if rnd(1,2)=1 then x="224 240 208 144 160"~word(rnd(1,5))+rnd(0,7)
        if o="/bit" then x="/"||x
      end
      when "rel" then x="$+"n+rnd(-128,127)
      when "addr11" then x=(at+2)%2048*2048+rnd(0,2047)
      when "addr16" then x=rnd(0,65535)
      otherwise x=o
    end
    if t\=="" then t=t","
    t=t||x
  end
  return m t
