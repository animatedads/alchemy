/* test_stm32.rex - the STM32F103: Cortex-M3, interrupts, timers, converter, DMA, serial port, and its assembler.
 * Expected numbers are worked out from the manuals, or come from QEMU where that is said.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0; nl="0A"x
here=.context~package~name; .local~here=here~left(here~lastPos("/"))
/* compiled programs */
m=load("hello"); m~run(200000); call is "clock of 72 MHz, serial port, 12 ticks of SysTick",m~status m~environment~output~translate("|","0A"x)~changestr("0D"x,""),"EXITED Hello|3004|12|"
call ok "and the clocks are those of the PLL",m~devices[1]~hertz=72000000 & m~devices[1]~bus(1)=2 & m~devices[1]~bus(2)=1
m=load("nvic"); m~run(400000)
call is "random interrupts, priorities, groups and masks: the hashes are QEMU's",m~environment~output~space~translate(" ","0A"x)~space,"6E641581 00000021 00000003 3748E801 00000045 00000003 8C24283B 00000064 00000003 D4077E6E 00000086 00000003"
m=load("tasks"); m~run(100000); call is "two tasks on two stacks, changed by PendSV, with a system call",m~status m~environment~output~strip("T","0A"x) m~notes~items,"EXITED abc 0"
m=load("timers"); log=.PinLog~new; m~devices[1]~watch=log; m~run(400000)
call is "timers: update with repetitions, measuring, encoder, two in a row, one-shot, emergency stop",m~status m~environment~output~translate("|","0A"x)~changestr("0D"x,"")~changestr(" |","|"),-
  "EXITED 3 1 |700 200 captured|37 0 encoder|-23 1 encoder|10 10 chained|0 0 1 one-shot|0 0 stopped|"~changestr(" |","|")
call is "three phases, centred, 1000 clocks, 20 of dead time: 2x125-20 and 2x400-20",log~widths("PA8") log~widths("PA10") log~rounds("PA8"),"230 780 1000"
call is "the other halves: 1000-250-20, 1000-800-20; alone it follows the reference: 500",log~widths("PB13") log~widths("PB15") log~widths("PB14"),"730 180 500"
call is "never both on, and always 20 clocks between",log~gaps("PA8","PB13") log~gaps("PA10","PB15"),"20 20"
call is "PWM on the edge, divided by 4: 30 and 75 of 100",log~widths("PA6") log~widths("PA7") log~rounds("PA7"),"120 300 400"
m=load("parts"); m~run(400000)
want="motor!2 2 2048 4095 1489 2048 4095 1489 924 samples|255 2 spi|DF8A8A2B 0270CD9D crc|1 512 bits|128 KB|1 woken|fed"
call is "echo by DMA, converter by timer and DMA, injected, SPI, CRC, bit-band, Stop",m~environment~output~translate("|","0A"x)~changestr("0D"x,"")~strip("T","|"),want
call is "and the watchdog at the end: 4 x 21 / 40000 of a second",m~status m~fault~code (m~fault~message~pos("16800 clocks")>0),"REFUSED WATCHDOG 1"
m=load("buses"); m~run(100000)
call is "I2C and CAN: temperature 1950, then 1A50, then no device; the count goes on",m~status m~environment~output~translate("|","0A"x),"EXITED 1950 07|1A50 08|8000?09|end|"
d=m~devices[1]; l=d~at("stm32i2c.1.log")~strip; call is "what went over the wires",l~left(l~pos("P S50w001007")),"S48w00 S48r1950P S50w0010 S50r06P"
call is "and on CAN; the frame 0FF did not pass the filter",d~at("stm32can.1.log")~strip,"200#01195007 200#011A5008 200#00800009"
call is "the EEPROM keeps it",d~at("stm32i2c.1.t50")~substr(33,2),"09"
/* the tape, a freeze in the middle, a run elsewhere */
m=load("timers"); m~run(6000); a=snapshot(m); f=.AsmState~new~freeze(m); t=.AsmState~new~thaw(f~encoded)
call is "frozen: the same bytes again",.AsmState~new~freeze(t)~digest,f~digest
m~goTo(1500); b=snapshot(m); m~goTo(0); m~goTo(1500); call is "to the beginning and forward again",snapshot(m),b
do 4500; m~step; end; call is "computed again from the middle",snapshot(m),a
t~run(1500); m~run(1500); call is "the thawed machine goes on in the same way",snapshot(t),snapshot(m)
m=load("buses"); m~run(1500); a=snapshot(m); f=.AsmState~new~freeze(m); t=.AsmState~new~thaw(f~encoded); do 1500; m~back; end; do 1500; m~forward; end
call is "both buses back to the start and forward",snapshot(m),a; t~run(900); m~run(900); call is "and thawed in the middle of a transfer",snapshot(t),snapshot(m)
m=load("tasks"); m~run(3000); request=.AsmRecording~request(m,1500); answer=asmRun(request); r=.AsmRecording~new(request,answer)~machine
m~run(1500); do while r~forward; end; call is "a recording with interrupts and two stacks",snapshot(r),snapshot(m)
do l over .array~of("=TIM1_CNT =4294967296","=stm32timer.1.c =abc","=pin.PC1 =1","=act =x","=stm32i2c.1.t48 =ABC","=stm32can.1.q =FF","=stm32can.1.log =","=nonsense =1")
  parse var l k v; call hostile "a hostile recording:" l,request,answer~changestr("END STEP_LIMIT","S 0 D1" k "-" v||nl||"END STEP_LIMIT")
end
e=.AsmEngine~text("stm32f103cb"); call ok "the engine for the STM32 is one text",e~pos("::requires")=0
/* assembly */
s=.stream~new(.local~here"../examples/blink.m3"); s~open("read"); text=s~charin(1,s~chars); s~close
m=.AsmMachines~build("stm32f103cb",text); log=.PinLog~new; m~devices[1]~watch=log; m~run(5000)
call is "blink.m3: ten times, 8000 clocks apart",m~status log~count("PC13") log~widths("PC13") m~notes~items,"EXITED 10 8000 0"
do l over .array~of("5050|movs r0,#0;movs r1,#100;again: adds r0,r1;subs r1,#1;bne again;bx lr","-1|mov r0,#-1;bx lr","305419896|ldr r0,=0x12345678;bx lr","7|movs r0,#5;cmp r0,#5;ite eq;addeq r0,#2;movne r0,#9;bx lr",-
  "-8|mov r0,#-32;asrs r0,#2;bx lr","33|movw r1,#1;movt r1,#2;ubfx r0,r1,#16,#4;add r0,r0,r1,lsl #5;uxth r0,r0;sub r0,#1;bx lr","6|push {r4,lr};movs r4,#3;bl twice;pop {r4,pc};twice: add r0,r4,r4;bx lr",-
  "3|adr r1,t;ldrb r0,[r1,#2];bx lr;t: .byte 1,2,3,4","-7|movs r0,#0;subs r0,#21;movs r1,#3;sdiv r0,r0,r1;bx lr","16|movs r1,#2;tbb [pc,r1];tt: .byte 2,3,4,0;nop;nop;movs r0,#16;bx lr")
  parse var l want "|" text; m=run(text); got=m~status; if m~fault\==.nil then got=m~fault~code m~fault~message; if got=="RETURNED" then got=m~cpu~resultValue; call is text,got,want
end
do l over .array~of("OUT_OF_RANGE|mov r0,#0x12345|ldr r0, =value","NEEDS_IT|addeq r0,#1|it eq","NOT_ON_THIS_CHIP|vadd.f32 s0,s1,s2|floating","NOT_ON_THIS_CHIP|add r0,r1,r2,lsl r3|Shift first","OUT_OF_RANGE|ldr r0,[r1,#5000]|4095",-
  "UNDEFINED_RESULT|ldr r0,[r0],#4|base","UNKNOWN_INSTRUCTION|moov r0,r1|MOV","NOT_ON_THIS_CHIP|.arm|ARM state","BAD_DIRECTIVE|.vector TIM9, main|TIM2","NO_SUCH_FORM|clz r0,#1|Rd, Rm","NEEDS_IT|it eq;addne r0,#1|expected",-
  "NOT_MODELLED|bx lr;.data;.word 5|copy it")
  parse var l code "|" text "|" hint; call onPaper code,text,hint
end
/* what a program does wrong on the chip */
do l over .array~of("UNINITIALISED|adds r0,r1,r2","UNMAPPED_ADDRESS|ldr r0,=0x30000000;ldr r1,[r0]","UNMAPPED_ADDRESS|ldr r0,=0x20005000;ldr r1,[r0]","WRITE_TO_CODE|ldr r0,=main;movs r1,#1;str r1,[r0]","NOT_A_REGISTER|ldr r0,=0x40000050;ldr r1,[r0]",-
  "NOT_MODELLED|ldr r0,=RCC_APB1ENR;ldr r1,=RCC_APB1ENR_WWDGEN;str r1,[r0];ldr r0,=WWDG_CR;movs r1,#1;str r1,[r0]","BAD_STATE_BIT|ldr r0,=main;bx r0","NO_HANDLER|svc 0","CHIP_RESET|ldr r0,=SCB_AIRCR;ldr r1,=0x05FA0004;str r1,[r0]",-
  "ADDRESS_ERROR|ldr r0,=0x20000001;movs r1,#0;movs r2,#0;strd r1,r2,[r0]","BREAKPOINT|bkpt 3","ABI_REGISTER|movs r4,#1;bx lr","HARD_FAULT|cpsid i;svc 0")
  parse var l code "|" text; m=run(text,"v: .space 4000"); got=m~status; if m~fault\==.nil then got=m~fault~code; if got=="RETURNED" then if m~notes~items>0 then got=m~notes[1]~code
  call is "refused:" text,got,code
end
m=run("movs r0,#0;movs r1,#0;movs r2,#0;movs r3,#0;go: push {r0-r3};b go","v: .space 19000"); call is "the stack runs into the variables",m~fault~code,"STACK_OVERFLOW"
base="ldr r3,=RCC_APB2ENR;ldr r2,=0x7FFF;str r2,[r3];"
do l over .array~of("CLOCK_OFF|ldr r0,=GPIOA_ODR;movs r1,#1;str r1,[r0]","DEBUG_PIN|"base"ldr r0,=GPIOB_CRL;ldr r1,=0x44442444;str r1,[r0]","PIN_SHARED|"base"ldr r0,=GPIOA_CRH;ldr r1,=0x444444B4;str r1,[r0];ldr r0,=USART1_CR1;ldr r1,=0x2008;str r1,[r0];ldr r0,=TIM1_CCER;movs r1,#16;str r1,[r0];ldr r0,=TIM1_BDTR;ldr r1,=0x8000;str r1,[r0]",-
  "FLASH_LATENCY|ldr r0,=RCC_CR;ldr r1,=0x10083;str r1,[r0];w: ldr r1,[r0];tst r1,#0x20000;beq w;ldr r2,=RCC_CFGR;ldr r1,=0x1D0000;str r1,[r2];ldr r1,=0x1010083;str r1,[r0];x: ldr r1,[r0];tst r1,#0x2000000;beq x;ldr r1,=0x1D0002;str r1,[r2]",-
  "USART_PIN|"base"ldr r0,=USART1_BRR;movs r1,#69;str r1,[r0];ldr r1,=0x2008;str r1,[r0,#4];movs r1,#65;str r1,[r0,#-4]","USART_OFF|"base"ldr r0,=USART1_DR;movs r1,#65;str r1,[r0]","SPI_NSS|"base"ldr r0,=SPI1_CR1;ldr r1,=0x244;str r1,[r0]",-
  "ADC_TRIGGER|"base"ldr r0,=ADC1_CR2;movs r1,#1;str r1,[r0];ldr r1,=0x400001;str r1,[r0]","AIRCR_KEY|ldr r0,=SCB_AIRCR;movs r1,#4;str r1,[r0]","WATCHDOG_LOCKED|ldr r0,=IWDG_RLR;movs r1,#4;str r1,[r0]","BACKUP_LOCKED|ldr r0,=RCC_APB1ENR;ldr r1,=0x18000000;str r1,[r0];ldr r0,=BKP_DR1;str r1,[r0]")
  parse var l code "|" text; m=run(text";bx lr"); got=m~status; if m~fault\==.nil then got=m~fault~code m~fault~message; do n over m~notes; got=got n~code; end
  call ok "noted:" code "-" got,m~status="RETURNED" & wordpos(code,got)>0
end
/* the buses used wrongly, and values that are none */
on="ldr r3,=RCC_APB1ENR;ldr r2,=0x2200000;str r2,[r3];ldr r3,=RCC_APB2ENR;ldr r2,=0x7FFF;str r2,[r3];"; pins="ldr r0,=GPIOB_CRL;ldr r1,=0xFF444444;str r1,[r0];"
i2c="ldr r0,=I2C1_CR1;movs r1,#8;str r1,[r0,#4];movs r1,#40;str r1,[r0,#28];movs r1,#1;str r1,[r0];"; go="ldr r1,=0x101;str r1,[r0];w: ldr r1,[r0,#20];cmp r1,#0;beq w;movs r1,#0x90;str r1,[r0,#16];x: ldr r1,[r0,#20];cmp r1,#0;beq x"
can="ldr r0,=CAN1_MCR;movs r1,#1;str r1,[r0];ldr r1,=0x001C0001;str r1,[r0,#28];movs r1,#16;str r1,[r0];w: ldr r1,[r0,#4];tst r1,#3;bne w;ldr r3,=CAN1_TI0R;movs r1,#0;str r1,[r3,#4];str r1,[r3,#8];ldr r1,=0x24600001;str r1,[r3];x: ldr r1,[r0,#8];tst r1,#1;beq x"
do l over .array~of("I2C_PIN|"i2c||go,"I2C_FREQ|"pins"ldr r0,=I2C1_CR1;movs r1,#36;str r1,[r0,#4];movs r1,#40;str r1,[r0,#28];movs r1,#1;str r1,[r0];"go,"I2C_TOO_FAST|"pins"ldr r0,=I2C1_CR1;movs r1,#8;str r1,[r0,#4];movs r1,#20;str r1,[r0,#28];movs r1,#1;str r1,[r0];"go,-
  "I2C_IDLE|"pins||i2c"movs r1,#5;str r1,[r0,#16]","CAN_NOT_INIT|ldr r0,=CAN1_BTR;movs r1,#1;str r1,[r0]","CAN_FILTER|ldr r0,=CAN1_FMR;movs r1,#0;str r1,[r0];movs r1,#1;str r1,[r0,#4]")
  parse var l code "|" text; m=run(on||text";bx lr"); got=m~status; if m~fault\==.nil then got=m~fault~code m~fault~message; do n over m~notes; got=got n~code; end
  call ok "noted:" code "-" got,m~status="RETURNED" & wordpos(code,got)>0
end
m=run(on||can";bx lr"); got=""; do n over m~notes; got=got n~code; end
call is "CAN with nobody there: one try, TERR, eight errors, and it is named",got~space m~devices[1]~f("CAN1_TSR","TERR0") m~devices[1]~f("CAN1_ESR","TEC") m~devices[1]~f("CAN1_ESR","LEC"),"CAN_PIN CAN_ALONE 1 8 3"
do l over .array~of("CAN1 123","CAN1 12#00","CAN1 800#","CAN1 123#001","CAN1 123#112233445566778899","CAN1 20000000#","I2C1:48 1","I2C1:48 3:00","I2C1:48 00=11","I2C1:48 xx")
  parse var l w v; call refusedValue m~devices[1],w,v
end
call ok "names of places",m~devices[1]~isPlace("I2C2:7F") & \m~devices[1]~isPlace("I2C1:80") & \m~devices[1]~isPlace("I2C3:10") & \m~devices[1]~isPlace("CAN2")
m=run("ldr r0,=RCC_APB2ENR;movs r1,#4;str r1,[r0];ldr r2,=GPIOA_CRL;ldr r1,=0x44444443;str r1,[r2];movs r1,#1;str r1,[r2,#16];ldr r0,[r2,#8];lsls r1,#16;str r1,[r2,#16];ldr r3,[r2,#8];add r0,r0,r3,lsl #4;bx lr")
call is "BSRR sets PA0 and resets it again",m~cpu~resultValue m~devices[1]~named("PA0"),"1 0"
m~goTo(m~recordedSteps); x=m~lastChange(m~devices[1],"GPIOA_ODR"); call is "who changed the output register last",x~instruction~mnemonic,"STR"
m=.AsmMachines~build("stm32f103cb"," .vector EXTI0, isr"nl"main: ldr r0,=RCC_APB2ENR"nl" movs r1,#5"nl" str r1,[r0]"nl" ldr r0,=EXTI_RTSR"nl" movs r1,#1"nl" str r1,[r0]"nl" ldr r0,=EXTI_IMR"nl" str r1,[r0]"nl" ldr r0,=NVIC_ISER0"nl" movs r1,#64"nl" str r1,[r0]"nl" movs r0,#0"nl" ldr r2,=n"nl" str r0,[r2]"nl"w: wfi"nl" ldr r0,[r2]"nl" cmp r0,#3"nl" bne w"nl" bx lr"nl"isr: ldr r0,=EXTI_PR"nl" movs r1,#1"nl" str r1,[r0]"nl" ldr r0,=n"nl" ldr r1,[r0]"nl" adds r1,#1"nl" str r1,[r0]"nl" bx lr"nl" .bss"nl"n: .space 4"nl)
m~devices[1]~addStimuli("0 PA0 0"nl"500 PA0 1"nl"600 PA0 0"nl"1000 PA0 1"nl"1200 PA0 0"nl"3000 PA0 1"nl); m~run(2000)
call is "three rising edges on PA0, asleep in between",m~status m~cpu~resultValue (m~cpu~at("CYCLES")>3000 & m~cpu~at("CYCLES")<3100),"RETURNED 3 1"
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

load: procedure; use arg name
  s=.stream~new(.local~here"soc/bin/"name".stm32.elf"); s~open("read"); p=.AsmElf~read(s~charin(1,s~chars)); s~close
  m=.AsmMachines~machineFor(.AsmMachines~newCpu(p~chip),p,copies("motor!",name="parts"))
  if wordpos(name,"timers parts buses")>0 then do; s=.stream~new(.local~here"soc/stm32/"name".stimuli"); s~open("read"); m~devices[1]~addStimuli(s~charin(1,s~chars)); s~close; end
  return m
run: procedure; use arg text,variables=""; signal on syntax name runNo
  t="main: "text~changestr(";",";"||"0A"x)~changestr(";","")||"0A"x; if variables\=="" then t=t" .bss"||"0A"x||variables||"0A"x
  m=.AsmMachines~build("stm32f103cb",t); m~run(20000); return m
runNo: f=faultFrom(condition("O")); say "cannot build:" text~left(60) f~message f~hint; return .AsmMachines~build("stm32f103cb","main: bx lr"||"0A"x)
onPaper: procedure; use arg code,text,hint
  signal on syntax name yes
  m=.AsmMachines~build("stm32f103cb","main: "text~changestr(";","0A"x)||"0A"x); call ok text "- it was taken",.false; return
yes: f=faultFrom(condition("O")); call ok code text "-" f~code f~message f~hint,f~code==code & (f~message f~hint)~pos(hint)>0; return
refusedValue: procedure; use arg d,w,v
  signal on syntax name refusedYes
  d~setRegister(w,v); call ok w v "- it was taken",.false; return
refusedYes: call is "refused from outside:" w v,faultFrom(condition("O"))~code,"BAD_VALUE"; return
hostile: procedure; use arg what,request,answer
  signal on syntax name hostileYes
  r=.AsmRecording~new(request,answer); call ok what "- it was taken",.false; return
hostileYes: call is what,faultFrom(condition("O"))~code,"BAD_RECORD"; return
snapshot: procedure; use arg m
  t=m~steps m~status m~environment~output
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress; t=t k"="v; end
  do p over m~memory~pagesInUse; b=m~memory~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end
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
::method count; expose log; use arg pin; if log[pin]==.nil then return 0; return log[pin]~items
::method widths                            /* lengths of the high pulses that come more than five times, or twice in a short log */
  expose log
  use arg pin
  return self~often(log[pin],1)
::method rounds
  expose log
  use arg pin
  up=.array~new; do x over log[pin]; if x[2]=1 then up~append(.array~of(x[1],1)); end
  return self~often(up,2)
::method often private
  use arg a,kind
  n=.directory~new
  do i=1 to a~items-1
    if kind=1 then if a[i][2]=0 then iterate
    d=a[i+1][1]-a[i][1]; if n[d]==.nil then n[d]=0; n[d]=n[d]+1
  end
  out=""; do d over n~allIndexes~sort; if n[d]>min(5,a~items/4) then out=out d; end
  return out~strip
::method gaps                              /* clocks from one going off to the other coming on; "both" when both are on */
  expose log
  use arg a,b
  all=.array~new; do x over log[a]; all~append(x[1]~right(12,"0") 1-x[2] 1); end; do x over log[b]; all~append(x[1]~right(12,"0") 1-x[2] 2); end
  on.1=0; on.2=0; off=""; n=.set~new
  do x over all~sort
    parse var x t low w
    if low then do; on.w=0; off=t; end
    else do; on.w=1; if off\=="" then n~put(t-off); if on.1 & on.2 then n~put("both"); end
  end
  return n~allItems~sort~toString("L"," ")
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45
