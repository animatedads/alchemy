/* Decoded instructions know the one behind them. Who changes that one, or watches, must not be led along an old link.  rexx test_links.rex
   Architecture: Tom Dyer. Code: Claude (Opus 5.6).
     1000 BALR 12,0   1002 LA 1,0   1006 LA 2,5   100A LA 3,3   100E CR 2,3   1010 BH 101C   1014 the change   101C NOP
     1020 LA 1,1(1)   1024 BCT 2,100E   1028 LPSW 1030
   In the rounds with 5 and 4 in register 2 the link from 101C to 1020 is made; in the third the instruction at 1020 is changed. */
numeric digits 20
bad=0
do w over .array~of("a byte 9240C02147000000 64","an OR 9640C02147000000 65","a move D203C01EC0FE0700 64","a word 5840C0FE5040C01E 64")
  h=w~word(3); add=w~word(4); c=program(h); do 50 until c~waiting; c~run(100); end
  call check c~gpr(1)=2+3*add,"changed by" w~subword(1,2)": register 1 is" c~gpr(1)", not" 2+3*add
end
c=program("4700000047000000"); w=.counter~new; c~run(24); c~trace=w; c~run(5); c~trace=.nil; call check w~n=5,"watched" w~n "of 5 instructions"
/* data first, then code in the same block; and code changed from outside, as a channel does */
c=.S370Cpu~new(.context~package~findProgram("s370.isa")); c~channels=.S370Channels~new
c~load(x2d("2000"),"411000015010030047F02004"x~overlay("0000"x,11)); c~loadPsw("0008000000002000"x); c~run(2); call check c~peek(x2d("300"),4)=="00000001"x,"a word stored where no code is"
c~load(x2d("400"),"41200009502003104120000A41200010"x); c~loadPsw("0008000000000400"x); c~run(2); call check c~peek(x2d("310"),4)=="00000009"x,"a word stored beside code"
c~loadPsw("0008000000000400"x); c~run(4); call check c~gpr(2)=16,"four in a row"; c~load(x2d("40C"),"41200011"x); c~loadPsw("0008000000000400"x); c~run(4); call check c~gpr(2)=17,"code changed from outside"
if bad then exit 1; say "PASS"; exit 0
check: use arg ok,what; if \ok then do; say "FAIL:" what; bad=1; end; return
program: procedure
  use arg h; c=.S370Cpu~new(.context~package~findProgram("s370.isa")); c~channels=.S370Channels~new
  c~load(x2d("1000"),x2c("05C0"||"41100000"||"41200005"||"41300003"||"1923"||"4720C01A"||h||"47000000"||"41110001"||"4620C00C"||"8200C02E"||"00000000"||"000A000000001234"))
  c~load(x2d("1100"),"41110040"x); c~loadPsw("0008000000001000"x); return c
::options digits 20
::class counter
::attribute n
::method init; self~n=0
::method note; self~n=self~n+1
::method event
::method interrupt
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
