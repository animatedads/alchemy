/* TR and TRT look only at those bytes of the table that they need: the rest of the 256 may be protected or not there at all.
   Found with the PL/I (F) compiler of TK5, whose phase FT has a table at the very end of its storage.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. */
numeric digits 20
a=.S370Cpu~new(.context~package~findProgram("s370.isa")); a~useBlocks(0); a~channels=.S370Channels~new; b=.S370Cpu~new(.context~package~findProgram("s370.isa")); b~channels=.S370Channels~new; blocks=b~useBlocks
bad=0; none=copies("00"x,16)
/*   instruction, operand at X'3000', table 16 bytes before the forbidden block, what must come: check, condition code, R1, R2, operand */
call try "TRT stays in front",       "DD", "0102030405"x, none~overlay("AA"x,4),          0, 1, 12290, "112233AA"x, "0102030405"x
call try "TRT finds nothing",        "DD", "0102030405"x, none,                           0, 0, 0, "11223344"x, "0102030405"x
call try "TRT stops in time",        "DD", "01020F80FF"x, none~overlay("BB"x,16),         0, 1, 12290, "112233BB"x, "01020F80FF"x
call try "TRT finds it in the last", "DD", "0102030406"x, none~overlay("CC"x,7),          0, 2, 12292, "112233CC"x, "0102030406"x
call try "TRT needs the rest",       "DD", "0102801111"x, none,                           4, 0, 0, "11223344"x, "0102801111"x
call try "TR stays in front",        "DC", "000102030F"x, "C0C1C2C3C4C5C6C7C8C9CACBCCCDCECF"x, 0, 0, 0, "11223344"x, "C0C1C2C3CF"x
call try "TR needs the rest",        "DC", "0001800203"x, "C0C1C2C3C4C5C6C7C8C9CACBCCCDCECF"x, 4, 0, 0, "11223344"x, "0001800203"x
/* the same with address translation: the page behind the table is missing. What comes next must not suffer: an operation exception
   leaves the address behind its instruction, X'1018'. In a table that needs the page, TR and TRT are to be done again: X'1010' and the missing address */
call page "TRT, page not needed", "DD", "0102030405"x, 1, 4120
call page "TR, page not needed",  "DC", "0102030405"x, 1, 4120
call page "TRT, page needed",     "DD", "0102100405"x, 17, 4112
call page "TR, page needed",      "DC", "0102100405"x, 17, 4112
say word("PASS FAIL",1+(bad>0)) "the end of a table: 11 cases," word("stepped-only stepped-and-in-blocks",1+blocks)"," bad "wrong"
exit bad>0
try: procedure expose a b blocks bad
  use arg what,op,data,table,check,cc,r1,r2,after
  s=.mutablebuffer~new(copies("00"x,65536)); s~overlay("00080000"x||d2c(3072,4),105); s~overlay("82000C08"x,3073)        /* a program check ends in a wait */
  s~overlay("0080000000001000"x,1); s~overlay(x2c("980F0400"op"0450006000"||"05A0"),4097)                                     /* LM; TR or TRT of 5 bytes at R5 with the table at R6; BALR keeps the condition code; STM */
  s~overlay(x2c("900F0500"),4109); s~overlay("82000C08"x,4113); s~overlay("000A000000000FFF"x,3081)
  s~overlay(d2c(0,4)||d2c(0,4)||"11223344"x||d2c(0,8)||d2c(12288,4)||d2c(20480-16,4),1025); s~overlay(data,12289); s~overlay(table,20465)
  do m=1 to 1+blocks
    c=a; if m=2 then c=b
    c~load(0,s~string); do g=0 to 31; c~setStorageKey(g*2048,128); end; c~setStorageKey(20480,24)
    c~loadPsw(s~substr(1,8)); c~run(20); got=c~peek(42,2)~c2d; x=""; if got\=check then x=x "check" got
    if check=0 then do; if c~peek(1284,4)~c2d\=r1 then x=x "R1" c~peek(1284,4)~c2x; if c~peek(1288,4)\==r2 then x=x "R2" c~peek(1288,4)~c2x; k=c~peek(1320,1)~c2d%16//4; if op="DD" then if k\=cc then x=x "condition code" k; end
    if c~peek(12288,5)\==after then x=x "operand" c~peek(12288,5)~c2x
    if x\=="" then do; bad=bad+1; say " " what word("stepped blocks",m)":" x; end
  end
  return
page: procedure expose a b blocks bad
  use arg what,op,data,check,where
  s=.mutablebuffer~new(copies("00"x,65536)); s~overlay("0008000000000C00"x,105); s~overlay("82000C08"x,3073); s~overlay("000A000000000FFF"x,3081); s~overlay("0008000000001000"x,1)
  s~overlay(x2c("980F0400B701060082000610"),4097); s~overlay(x2c(op"0450006000"),4113); s~overlay("0000"x,4119)                    /* LM, LCTL, LPSW; TR or TRT; no operation at all */
  s~overlay("0080000000006000"x,1537); s~overlay("0408000000001010"x,1553); s~overlay("F0006100"x,24577)                           /* 4 KB pages, 64 KB segments */
  do i=0 to 15; s~overlay(d2c(i*16+8*(i=5),2),24833+2*i); end; s~overlay(copies("00"x,20)||d2c(12288,4)||d2c(20464,4),1025); s~overlay(data,12289)
  do m=1 to 1+blocks
    c=a; if m=2 then c=b
    c~load(0,s~string); do g=0 to 31; c~setStorageKey(g*2048,0); end; c~loadPsw(s~substr(1,8)); c~run(20); x=""
    if c~peek(142,2)~c2d\=check then x=x "check" c~peek(142,2)~c2d; if c~peek(44,4)~c2d\=where then x=x "address" c~peek(44,4)~c2x; if check=17 then if c~peek(144,4)~c2d\=20480 then x=x "missing" c~peek(144,4)~c2x
    if check=17 then if c~peek(12288,5)\==data then x=x "something was stored"
    if x\=="" then do; bad=bad+1; say " " what word("stepped blocks",m)":" x; end
  end
  return
::requires "S370Cpu.cls"
::requires "S370Channel.cls"
