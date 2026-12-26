/* test_fpga.rex - an FPGA behind each chip: values, the tape, refusals, freezing, recordings, damaged netlists.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~passed=0; .local~failed=0; nl="0A"x
here=.context~package~name; here=here~left(here~lastPos("/"))
/* result, value, leds, clocks: as the original Verilog gives them on Icarus, see witness/fpga_bus.rex */
want=.directory~new
do l over .array~of("x86-64 64 11 1234605617577359241 10 78","x86-64 32 15 2573629321 10 106","m68000 32 7 295252805 10 60","m68000 16 11 4505 10 96",-
    "riscv32 64 5 287480132 9 46","riscv32 32 5 287480132 9 46","armv4t 64 6 287480132 0 51","armv4t 32 6 287480132 0 51","ch32v003 32 4 287480132 0 34",-
    "mos6502 16 5 91 10 48","mos6502 8 5 91 10 48","z80 16 7 4660 10 204","z80 8 8 52 10 204","mcs51 16 0 23040 0 31","mcs51 8 3 90 0 31")
  want[l~subword(1,2)]=l~subword(3)
end
memories=.array~of("paged","sparse","cache"); turn=0
do one over .Probe~all
  turn=turn+1; m=.Probe~machine(one,memories[turn//3+1]); d=m~devices[1]; who=one[1] one[3]
  first=snapshot(m)
  how=m~run(100); r=m~cpu~resultValue; if one[1]="ch32v003" then r=m~cpu~at("A0")
  call is who "on" memories[turn//3+1],r d~named("value") d~named("leds") d~at("CLOCKS"),want[who]
  end_=snapshot(m); middle=m~steps%2
  m~goTo(middle); half=snapshot(m); m~goTo(0)
  call is who "back to the beginning",snapshot(m),first
  m~goTo(m~recordedSteps)
  call is who "forward from the tape",snapshot(m),end_
  m~goTo(middle); do while m~step; end                       /* computed again from the middle */
  call is who "computed again from the middle",snapshot(m),end_
  m~goTo(middle); f=.AsmState~new~freeze(m); t=.AsmState~new~thaw(f~encoded)
  call is who "frozen: the same bytes again",.AsmState~new~freeze(t)~digest,f~digest
  call is who "thawed in the middle",snapshot(t),half
  t~run(100)
  call is who "and goes on to the same end",snapshot(t),end_
end
/* a run elsewhere */
one=.Probe~all[11]; m=.Probe~machine(one)
request=.AsmRecording~request(m,100,.array~of(.array~of(8,"pin","switches",6)))
answer=asmRun(request); rec=.AsmRecording~new(request,answer); r=rec~machine
m~run(8); m~poke(m~devices[1],"switches",6); m~run(100)
do while r~forward; end
call is "a recording with a pin set on the way",snapshot(r) rec~outcome,snapshot(m) "RETURNED"
r~goTo(4); m~goTo(4)
call is "the recording goes back",snapshot(r),snapshot(m)
do bad over .array~of(" D1 =Q "," D1 =CLOCKS "," D2 =Q ")
  damaged=answer~changestr(" D1 =CLOCKS ",bad)
  if bad=" D1 =CLOCKS " then damaged=answer~changestr("D1 =CLOCKS =2 =6","D1 =CLOCKS =2 =x")
  call refused "a hostile recording:" bad~strip,"BAD_RECORD",damaged,request
end
text=.AsmEngine~text("mos6502",.true)
call ok "the engine with the FPGA is one text",text~pos("::requires")=0 & text~pos("SB_LUT4")>0 & .AsmEngine~text("mos6502")~pos("SB_LUT4")=0
/* what goes wrong has a name */
p8=.Probe~netlist(8)
call run6502 "never answers","LDA $D007","BUS_TIMEOUT"
call run6502 "answers with err_o","LDA $D006","BUS_ERROR"
call run6502 "reads past the window","LDA $D010","UNMAPPED_ADDRESS"
call run6502 "runs into the window","JMP $D000","EXECUTE_DATA"
call run6502 "a pin nobody drives","LDA $D004"nl" STA $01F0"nl" CMP #1","UNINITIALISED"
m=.AsmMachines~build("riscv32","main: li t0,0x40000000"nl" lw a0,14(t0)"nl" ret"nl); m~cpu~checkAbi=0
m~attach(.AsmMachines~newFpga(p8),x2d("40000000"),"",16)
m~run(9); call is "a transfer over the edge is refused",m~fault~code,"ADDRESS_ERROR"
m=.AsmMachines~build("x86-64","main: mov rax,0x40000000"nl" mov eax,[rax+14]"nl" ret"nl); m~attach(.AsmMachines~newFpga(p8),x2d("40000000")); m~run(9)
call is "past the end of the window",m~fault~code,"UNMAPPED_ADDRESS"
m=.AsmMachines~build("x86-64","main: mov rax,0x40000000"nl" mov eax,[rax+14]"nl" ret"nl); m~memory~map(x2d("40000010"),16,"rw","more"); m~attach(.AsmMachines~newFpga(p8),x2d("40000000")); m~run(9)
call is "half in the window, half in memory",m~fault~code,"DEVICE_EDGE"
m=.AsmMachines~build("x86-64","main: mov rax,0x3FFFFFFE"nl" mov eax,[rax]"nl" ret"nl); m~memory~map(x2d("3FFFFFF0"),16,"rw","before"); m~attach(.AsmMachines~newFpga(p8),x2d("40000000")); m~run(9)
call is "half in memory, half in the window",m~fault~code,"DEVICE_EDGE"
m=.Probe~machine(.Probe~all[11]); before=snapshot(m)
m~cpu~set("PC",m~cpu~pc); m2=.AsmMachines~build("mos6502","main: LDA $D000"nl" LDA $D006"nl); d2=m2~attach(.AsmMachines~newFpga(p8),53248); m2~step; a=snapshot(m2); m2~step
call is "a refused transfer leaves no trace",m2~status snapshot(m2)~substr(1+snapshot(m2)~pos(" ",3)),"REFUSED" a~substr(1+a~pos(" ",3))
m2~back; m2~goTo(0); m2~goTo(1); call is "and the machine goes on after it",snapshot(m2),a
/* attaching */
call tried "over the program","MAP_OVERLAP",p8,0,""
call tried "beyond the chip","BAD_WINDOW",p8,65530,""
call tried "in a memory that is not there","NO_SUCH_MEMORY",p8,53248,"XDATA"
m=.AsmMachines~build("ch32v003",.Probe~all[9][4]); code="none"; signal on syntax name x1
m~attach(.AsmMachines~newFpga(.Probe~netlist(32)),x2d("40000000"))
x1: if var("co") then nop; code=faultFrom(condition("O"))~code; signal on syntax
call is "over the chip's own devices",code,"BAD_WINDOW"
/* netlists */
bus=".inputs clk_i stb_i we_i dat_i[0] dat_i[1] dat_i[2] dat_i[3] dat_i[4] dat_i[5] dat_i[6] dat_i[7]"nl".outputs ack_o"nl
good=".model hand"nl||bus||".names stb_i ack_o"nl"1 1"nl||".latch n q[0] re clk_i 0"nl||".names stb_i we_i dat_i[0] q[0] n"nl"111- 1"nl"0--1 1"nl"-0-1 1"nl".end"nl
d=.AsmMachines~newFpga(good); m=.AsmMachines~build("mos6502","main: LDA #3"nl" STA $D000"nl" RTS"nl); m~attach(d,53248); m~run(9)
call is "a design written by hand",d~named("q") d~windowSize d~at("CLOCKS"),"1 1 12"
do l over .array~of("NOT_MODELLED|.latch n q[0] re clk_i 0|.latch n q[0] ah clk_i 0","NOT_MODELLED|.latch n q[0] re clk_i 0|.latch n q[0] re stbq 0"nl".latch n stbq re clk_i 0",-
   "NO_BUS|stb_i we_i dat|strobe we_i dat","NO_BUS|.outputs ack_o|.outputs done","NO_BUS| dat_i[7]|","NO_BUS|stb_i we_i dat_i[0] dat_i[1]|stb_i dat_i[0] dat_i[1]","TWO_DRIVERS|.latch n q[0]|.latch n ack_o",-
   "BAD_NETLIST|111- 1|111- 2","BAD_NETLIST|111- 1|111 1","BAD_NETLIST|111- 1|111- 0","BAD_NETLIST|.end|.model two","BAD_NETLIST|.model hand|","BAD_NETLIST|.latch n q[0] re|.lotch n q[0] re",-
   "UNKNOWN_CELL|.end|.gate SB_NOTHING A=n","UNKNOWN_CELL|.end|.gate $_DFF_P_ C=clk_i","NOT_MODELLED|.end|.gate SB_PLL40_CORE A=n","BAD_NETLIST|.end|.gate SB_LUT4 O=z I0=n"nl".param LUT_INIT 012",-
   "MIXED_FAMILIES|.end|.gate SB_LUT4 O=z I0=n"nl".gate LUT1 F=y I0=n","COMBINATIONAL_LOOP|.end|.names a1 b1"nl"1 1"nl".names b1 stb_i a1"nl"11 1","NOT_MODELLED|.names stb_i ack_o|.names clk_i ack_o",-
   "BAD_NETLIST|.end|.names a b c \","NOT_MODELLED|.names stb_i ack_o"nl"1 1|.names stb_i a b c d e f g h ack_o"nl"1-------- 1")
  parse var l code "|" from "|" to
  call netlist code,good~changestr(from,to)
end
call netlist "TOO_LARGE",copies("#",8000001)
do kind over .array~of("multiply_gowin","multiply_plain")
  s=.stream~new(here"fpga/"kind".blif"); s~open("read"); t=s~charin(1,s~chars); s~close
  s=.stream~new(here"../examples/multiply.a65"); s~open("read"); p=s~charin(1,s~chars); s~close
  m=.AsmMachines~build("mos6502",p); d=m~attach(.AsmMachines~newFpga(t),53248); m~run(100)
  call is kind,m~status m~cpu~resultValue d~named("product"),"RETURNED 240 240"
end
/* time */
do l over .array~of("0 28","1 39","5 195"); parse var l n clocks
  m=.AsmMachines~build("mos6502",p~changestr("BNE wait","NOP")); d=m~attach(.AsmMachines~newFpga(t,n),53248); m~run(100)
  if n=0 then call ok "no clocks but for transfers",d~at("CLOCKS")<20
  else call ok n "clocks for each clock of the chip",d~at("CLOCKS")=n*m~cpu~at("CYCLES")
end
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

snapshot: procedure                        /* everything but the tape */
  use arg m
  t=m~steps m~status m~environment~output
  do k over m~cpu~stateKeys~sort; v=m~cpu~at(k); if v~isA(.AsmFrame) then v="call" v~returnAddress; t=t k"="v; end
  do x over m~memories; if x~space="" | x~space="IRAM" then do p over x~pagesInUse; b=x~peek(p,256); if b~pos("1",257)>0 then t=t p"="||b; end; end
  do d over m~devices
    do k over d~stateKeys~sort; v=d~at(k); if k\="BUS" & v\==.nil then t=t k"="v; end
    do n over d~outputNames; t=t n"="d~named(n); end                /* made from the nets, not from the state */
  end
  return t
ok: procedure; use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
  return
is: procedure; use arg what,got,want
  call ok what,got==want
  if got\==want then do; say "   got " got~left(200); say "   want" want~left(200); end
  return
refused: procedure; use arg what,code,answer,request
  signal on syntax name yes
  r=.AsmRecording~new(request,answer); call ok what "- it was taken",.false; return
yes: call is what,faultFrom(condition("O"))~code,code; return
run6502: procedure expose p8 nl; use arg what,source,code
  m=.AsmMachines~build("mos6502","main: "source||nl" RTS"nl); m~attach(.AsmMachines~newFpga(p8),53248); m~run(9)
  got=m~status; if m~fault\==.nil then got=m~fault~code
  call is what,got,code
  return
tried: procedure expose nl; use arg what,code,t,at,space
  signal on syntax name yes
  m=.AsmMachines~build("mos6502","main: RTS"nl); if at=0 then at=m~program~entry
  m~attach(.AsmMachines~newFpga(t),at,space); call ok what "- it was taken",.false; return
yes: call is what,faultFrom(condition("O"))~code,code; return
netlist: procedure; use arg code,t
  signal on syntax name yes
  d=.AsmMachines~newFpga(t); call ok "netlist" code "- it was taken",.false; return
yes: call is "netlist" t~length,faultFrom(condition("O"))~code,code; return
::requires "fpga/Probe.cls"
::requires "AsmState.cls"
::requires "AsmEngine.cls"
::requires "AsmRecording.cls"
::options digits 45
