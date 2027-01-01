/* v0.10: ENTRY, BLOCK DATA, NAMELIST, Hollerith.
   Architecture: Tom Dyer; Claude's point 4, REQ-00015825.
   Muse (Muse Spark 1.3). Written before the code. */
fails = 0
/* ENTRY: alternate entry sharing locals and statics */
call exact "entry-sub", -
  "PROGRAM T|INTEGER R|CALL SETV(10)|CALL GETV(R)|WRITE(*,*) R|END|" || -
  "SUBROUTINE S(X)|INTEGER X,T|SAVE T|ENTRY SETV(X)|T=X|RETURN|ENTRY GETV(Y)|Y=T|RETURN|END", "10/"
call exact "entry-func", -
  "PROGRAM T|WRITE(*,*) F(3),G(4)|END|" || -
  "INTEGER FUNCTION F(X)|INTEGER X|F=X*2|RETURN|ENTRY G(X)|G=X*3|RETURN|END", "6 12/"
/* BLOCK DATA initialises COMMON before the program runs */
call exact "block-data", -
  "PROGRAM T|COMMON /C/ I,J|WRITE(*,*) I,J|END|" || -
  "BLOCK DATA|COMMON /C/ I,J|DATA I,J/7,8/|END", "7 8/"
call exact "block-data-named", -
  "PROGRAM T|COMMON I|WRITE(*,*) I|END|" || -
  "BLOCK DATA INIT|COMMON I|DATA I/42/|END BLOCK DATA INIT", "42/"
/* NAMELIST write and read */
call exact "namelist-write", -
  "PROGRAM T|INTEGER A|REAL B|A=3|B=1.5|NAMELIST /NL/ A,B|WRITE(*,NML=NL)|END", -
  "&NL A=3, B=1.5 //"
e = .FtEngine~new
e~input = "&NL A=9, B=2.5 /"
r = e~run("PROGRAM T|INTEGER A|REAL B|NAMELIST /NL/ A,B|READ(*,NML=NL)|WRITE(*,*) A,B|END"~changeStr("|", "0A"x))
got = r["output"]~changeStr("0A"x, "/")
if got \= "9 2.5/" then do
  fails = fails + 1; say "FAIL namelist-read" r["outcome"] "["got"]" r["what"]
end
/* Hollerith in DATA and FORMAT */
call exact "hollerith-data", -
  "PROGRAM T|CHARACTER*4 C|DATA C/4HABCD/|WRITE(*,*) C|END", "ABCD/"
call exact "hollerith-int", -
  "PROGRAM T|INTEGER I|DATA I/4HABCD/|WRITE(*,*) I|END", "1094861636/"
call exact "hollerith-format", -
  "PROGRAM T|WRITE(*,10)|10 FORMAT(5HHELLO)|END", "HELLO/"
call exact "hollerith-format-var", -
  "PROGRAM T|INTEGER A|A=7|WRITE(*,10) A|10 FORMAT(2HA=,I2)|END", "A= 7/"
if fails = 0 then say "PASS v10"
else say "FAIL v10" fails
exit fails
exact:
procedure expose fails
use arg name, body, want
src = body~changeStr("|", "0A"x)
r = .FtEngine~new~run(src)
got = r["output"]~changeStr("0A"x, "/")
if r["outcome"] \= "RETURN" | got \= want then do
  fails = fails + 1
  say "FAIL" name r["outcome"] "["got"] want ["want"]" r["what"]
end
return
::requires "FtEngine.cls"
