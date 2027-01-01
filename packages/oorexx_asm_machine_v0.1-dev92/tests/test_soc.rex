/* test_soc.rex - whole chips: a processor with its timers, converters, ports and interrupts.
 * The expected numbers are worked out from the data sheets, not taken from a run.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0; nl="0A"x
here=.context~package~name; .local~here=here~left(here~lastPos("/"))
/* compiled programs: what they send on the serial port */
call program "timers","atmega328p","",.array~of("normal ovf 39","compa 39","compb 39","tcnt 0","normal ovf 4","compa 5","compb 5","tcnt 28","normal ovf 0","compa 1","compb 0","tcnt 156","normal ovf 0","compa 0","compb 0","tcnt 39",-
  "ctc ovf 0","compa 25","compb 25","fast ovf 4","compa 5","compb 4","phase ovf 2","compa 5","compb 5","timer2 /32 ovf 1","latency below 40 1","five 5","icr top 1","tcnt1 4660","ocr1b 43981",".")
call program "serial","atmega328p","",.array~of("FIRST LINE","SECOND ONE","sum 2018","got 22",".xone character at 9600 104",".")
call program "pins","atmega328p","",.array~of("pinb pull-up and output 48","turned 0","int0 falling 5","int1 any 4","pin changes 3","captures 4","period 1 250","period 2 500","period 3 1000",".")
call program "pins","atmega2560","",.array~of("pinb pull-up and output 48","turned 0","int0 falling 0","int1 any 0","pin changes 3","captures 4","period 1 250","period 2 500","period 3 1000",".")
call program "analog","atmega2560","PF0=0mV PF1=1250mV PF2=2500mV PF3=4999mV",.array~of("channel 0","channel 256","channel 512","channel 1023","high byte 64","free running 512","13 clocks of 32 1",".")
/* pulse widths at the pins, in clocks */
m=load("pwm","atmega328p"); log=.PinLog~new; m~devices[1]~watch=log; m~run(200000)
call is "PWM: fast, compare 60 and 200 of 255, divided by 8; up and down, 100 of 255; turning round at 40",log~widths("PB3")~toString("L"," "),"488 1608 1600 328"
call is "PWM: timer 1 to 499, compare 125 and 375",log~widths("PB1")~toString("L"," ") log~widths("PB2")~toString("L"," ") log~rounds("PB1")~toString("L"," "),"126 376 500"
/* the controller: the tape, a freeze in the middle, a run elsewhere */
m=load("control","",.true); m~run(9000); a=snapshot(m)
f=.AsmState~new~freeze(m); t=.AsmState~new~thaw(f~encoded)
call is "frozen: the same bytes again",.AsmState~new~freeze(t)~digest,f~digest
m~goTo(2000); b=snapshot(m); m~goTo(0); m~goTo(2000); call is "to the beginning and forward again",snapshot(m),b
do 7000; m~step; end; call is "computed again from the middle",snapshot(m),a
t~run(3000); m~run(3000); call is "the thawed machine goes on in the same way",snapshot(t),snapshot(m)
m=load("control","",.true); request=.AsmRecording~request(m,3000,.array~of(.array~of(1000,"pin","PD2","0")))
answer=asmRun(request); r=.AsmRecording~new(request,answer)~machine
m~run(1000); m~poke(m~devices[1],"PD2","0"); m~run(1999); do while r~forward; end
call is "a recording with the emergency stop on the way",snapshot(r),snapshot(m)
call ok "and the stop was seen",m~devices[1]~get("OCR0A")=0 & answer~pos("#")>=0 & m~devices[1]~get("TCCR0A")=3
do l over .array~of("=TCNT1L =300","=avrtimer.0.c =abc","=pin.PX9 =1","=nonsense =1")
  parse var l k v; call hostile "a hostile recording:" l,request,answer~changestr("END STEP_LIMIT","S 0 D1" k "-" v||nl||"END STEP_LIMIT")
end
call ok "the engine for the ATmega is one text",.AsmEngine~text("atmega328p")~pos("::requires")=0
/* assembly */
m=run("start: ldi r16,lo8(RAMEND)"nl" out SPL,r16"nl" ldi r17,0b1010"nl" sts 0x0100,r17"nl" lds r24,0x100"nl" cbr r24,2"nl" lsl r24"nl" tst r24"nl" brne on"nl" inc r24"nl"on: sbrc r24,4"nl" subi r24,-1"nl" cli"nl"stop: rjmp stop"nl)
call is "a program from the reset vector ends with a jump to itself",m~status m~cpu~at("R24"),"EXITED 17"
call is "names of registers and bits",run("main: ldi r24,(1<<WGM12)|_BV(CS10)"nl" ldi r25,0"nl" ret"nl)~cpu~resultValue,"9"
do l over .array~of("NOT_ON_THIS_CHIP|out TCCR1B,r16|LDS and STS","BAD_OPERAND|ldi r5,1|r16 to r31","BAD_OPERAND|adiw r25,1|r24, r26","OUT_OF_RANGE|ldi r16,300|","NOT_ON_THIS_CHIP|spm|boot loader","BAD_OPERAND|movw r1,r2|even","UNKNOWN_INSTRUCTION|ldj r16,1|LDI","NO_SUCH_FORM|ld r0,q|","OUT_OF_RANGE|sbi PORTB,8|")
  parse var l code "|" text "|" hint; call onPaper code,text,hint
end
do l over .array~of("UNINITIALISED|add r2,r3","NOT_A_REGISTER|ldi r16,1;sts 0x65,r16","NOT_MODELLED|ldi r16,4;sts TWCR,r16","NO_HANDLER|ldi r16,1;sts TIMSK0,r16;out TCCR0B,r16;sei;go: rjmp go",-
   "WATCHDOG|ldi r16,0x18;ldi r17,8;sts WDTCSR,r16;sts WDTCSR,r17;go: nop;rjmp go","UNINITIALISED|ldi r16,0xC7;sts ADCSRA,r16;go: nop;rjmp go","UNMAPPED_ADDRESS|ldi r30,0;ldi r31,0x70;ld r16,Z","UNMAPPED_ADDRESS|ldi r30,0;ldi r31,0x70;lpm r16,Z",-
   "BAD_RETURN|ldi r16,5;push r16;ret","UNDEFINED_RESULT|ldi r26,0;ldi r27,1;ld r26,X+","STACK_OVERFLOW|nop;go: rcall go")
  parse var l code "|" text; m=run("main: "text~changestr(";",nl||" ")~changestr(" go:","go:")||nl||" .dseg"||nl||"v: .byte 2000"||nl)
  got=m~status; if m~fault\==.nil then got=m~fault~code; call is "refused:" text,got,code
end
do l over .array~of("FLOATING_PIN|sbic PINB,3;nop","USART_OFF|ldi r16,1;sts UDR0,r16","WATCHDOG_LOCKED|ldi r16,8;sts WDTCSR,r16;ldi r16,0;sts WDTCSR,r16","EEPROM_LOCKED|sbi EECR,1")
  parse var l code "|" text; m=run("main: "text~changestr(";",nl||" ")||nl||" cli"nl"go: rjmp go"nl); got=""; do n over m~notes; got=got n~code; end
  call ok "noted:" code "-" got,got~pos(code)>0
end
m=.AsmMachines~build("atmega328p"," rjmp go"nl" .vector INT0"nl" rjmp isr"nl"go: sbi EIMSK,0"nl" ldi r16,2"nl" sts EICRA,r16"nl" clr r18"nl" sei"nl"w: tst r18"nl" breq w"nl" cli"nl"e: rjmp e"nl"isr: inc r18"nl" reti"nl)
m~devices[1]~addStimuli("0 PD2 1"nl"100 PD2 0"nl); m~run(400); codes=""; do n over m~notes; codes=codes n~message~word(1); end
call is "a handler that leaves SREG changed is noted, and the interrupt came",m~status (codes~pos("SREG")>0) m~cpu~at("R18"),"EXITED 1 1"
m~goTo(m~recordedSteps); s=m~lastChange(m~cpu,"R18"); call is "why R18: the handler",s~instruction~mnemonic,"INC"
call tooBig
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

load: procedure; use arg name,chip,example=.false
  f=.local~here"soc/bin/"name"."chip".elf"; if example then f=.local~here"../examples/control.elf"
  s=.stream~new(f); s~open("read"); p=.AsmElf~read(s~charin(1,s~chars)); s~close; input=""
  if name="serial" then input=textOf_("soc/serial.input")
  m=.AsmMachines~machineFor(.AsmMachines~newCpu(p~chip),p,input)
  if name="pins" then m~devices[1]~addStimuli(textOf_("soc/pins.stimuli"))
  if example then m~devices[1]~addStimuli("0 PC2 1500mV"||"0A"x||"0 PD2 1"||"0A"x)
  return m
textOf_: procedure; use arg f; s=.stream~new(.local~here||f); s~open("read"); t=s~charin(1,s~chars); s~close; return t
program: procedure; use arg name,chip,pins,want
  m=load(name,chip)
  do x over pins~makearray(" "); parse var x a "=" b; m~devices[1]~setRegister(a,b); end
  how=m~run(400000)
  call is name "on the" chip,how m~environment~output~strip("T","0A"x),"EXITED" want~makestring("L","0A"x)
  return
run: procedure; use arg text; signal on syntax name runNo; m=.AsmMachines~build("atmega328p",text); m~run(400000); return m
runNo: co=condition("O"); say "cannot build:" text~translate("|","0A"x) faultFrom(co)~message; return .AsmMachines~build("atmega328p","main: ret"||"0A"x)
onPaper: procedure; use arg code,text,hint
  signal on syntax name yes
  m=.AsmMachines~build("atmega328p","main: "text||"0A"x); call ok text "- it was taken",.false; return
yes: f=faultFrom(condition("O")); call ok code text "-" f~code f~message f~hint,f~code==code & (hint=="" | (f~message f~hint)~pos(hint)>0); return
hostile: procedure; use arg what,request,answer
  signal on syntax name hostileYes
  r=.AsmRecording~new(request,answer); call ok what "- it was taken",.false; return
hostileYes: call is what,faultFrom(condition("O"))~code,"BAD_RECORD"; return
tooBig: procedure
  signal on syntax name tooBigYes
  m=.AsmMachines~build("atmega328p","main: ret"||"0A"x||" .dseg"||"0A"x||"v: .byte 2049"||"0A"x); call ok "too many variables were taken",.false; return
tooBigYes: call is "too many variables",faultFrom(condition("O"))~code,"DOES_NOT_FIT"; return
snapshot: procedure; use arg m
  t=m~steps m~status m~environment~output
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress; t=t k"="v; end
  do x over m~memories; if x~space\=="EEPROM" then do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  d=m~devices[1]; do k over d~stateKeys~sort; if d~at(k)\==.nil then t=t k"="d~at(k); end
  do n over d~outputNames; t=t n"="d~named(n); end
  return t
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
  return
is: procedure; use arg what,got,want
  call ok what,got==want
  if got\==want then do; p=compare(got,want); say "   got " got~substr(max(1,p-60),160)~translate("|","0A"x); say "   want" want~substr(max(1,p-60),160)~translate("|","0A"x); end
  return
::class PinLog                             /* a logic analyser */
::method init; expose log; log=.directory~new
::method pinMoved
  expose log
  use arg pin,old,new,now
  if log[pin]==.nil then log[pin]=.array~new
  log[pin]~append(.array~of(now,new))
::method widths                            /* the lengths of high pulses that come at least twice, in order */
  expose log
  use arg pin
  return self~repeated(log[pin],1)
::method rounds
  expose log
  use arg pin
  up=.array~new; do x over log[pin]; if x[2]=1 then up~append(.array~of(x[1],1)); end
  return self~repeated(up,2)
::method repeated private
  use arg a,kind
  out=.array~new; last=0
  do i=1 to a~items-1
    if kind=1 then if a[i][2]=0 then iterate
    d=a[i+1][1]-a[i][1]
    if d=last then if out~index(d)==.nil then out~append(d)
    last=d
  end
  return out
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45
