/* What a program in the problem state may do: every control instruction once, here and on the witness.  rexx privilege.rex
   HERCULES names the program folder of the witness. Each case is entered by LPSW and left by its program interruption or an SVC;
   the old PSW (interruption code, condition code, address) is what is compared.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
i="0812 0912 80000D00 82000D00 9C000D00 9D000D00 9D010D00 9E000D00 9F000D00 AC000D00 AD000D00 AE120D00 B1200D00 B6220D00 B7220D00" ,
  "B2020D00 B2030000 B2040D00 B2050D00 B2060D00 B2070D00 B2080D00 B2090D00 B20A0000 B20A0010 B20B0000 B20D0000 B2100D00 B2110D00 B2120D00 B2130800" ,
  "B2210024 B2220020 B2290024 B22A0024 B22B0024 E5010D000000 0420 1A22 1910"
low=copies("00"x,4096)
low=low~overlay("0000000000000190"x,1)~overlay("0000000000000250"x,97)~overlay("0000000000000240"x,105)       /* restart, SVC new, program new */
low=low~overlay("58E0030058F0030447F00200"x,x2d(190)+1)~overlay("8200E010"x,x2d(200)+1)~overlay("D207E038002847F00260"x,x2d(240)+1)~overlay("D207E0380020"x,x2d(250)+1)~overlay("41E0E04046F0020082000308"x,x2d(260)+1)
low=low~overlay(d2c(4096,4)||d2c(i~words,4)||"0002000000000FFF"x,x2d(300)+1); b=.mutablebuffer~new(low)
do k=1 to i~words; at=4096+(k-1)*64; b~append(("00010000"x||d2c(at+32,4))~right(24,"00"x)~left(32,"00"x)||(x2c(i~word(k))||"0A00"x)~left(32,"00"x)); end
dir=.context~package~name; dir=dir~left(dir~lastpos("/")); f="/tmp/priv."random(1,99999); s=.stream~new(f); s~open("write replace"); s~charout(b~string); s~close
cpu=.S370Cpu~new(.context~package~findProgram("s370.isa")); cpu~channels=.S370Channels~new; cpu~load(0,b~string); cpu~loadPsw(cpu~peek(0,8)); why=cpu~run(10000); ours=cpu~peek(0,b~length)
if why\="WAIT" then do; say "FAIL: stopped by" why cpu~reason; exit 1; end
address command "sh" dir"hercules.sh" f f".w >/dev/null"; w=.stream~new(f".w"); w~open("read binary"); his=w~charin(1,b~length); w~close; address command "rm -f" f f".w"
bad=0; none="0000000000000000"x
do k=1 to i~words; a=ours~substr(4096+(k-1)*64+57,8); h=his~substr(4096+(k-1)*64+57,8); if a\==h | a==none then do; bad=bad+1; say i~word(k) "ours" a~c2x "witness" h~c2x; end; end
say word("PASS FAIL",1+(bad>0)) i~words "instructions in the problem state," bad "different"; exit bad>0
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
