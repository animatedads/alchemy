/* v0.8: platform object + storage by bytes.
   Architecture: Tom Dyer; Claude's points 1-2, REQ-00015825.
   Muse (Muse Spark 1.3). Written before the code. */
fails = 0
/* COMMON: complex aliases two reals, by bytes */
call exact "common-complex-reals", -
  "PROGRAM T|COMPLEX Z|REAL A,B|COMMON /C/ Z|Z=(3.0,4.0)|CALL S|END|" || -
  "SUBROUTINE S|REAL A,B|COMMON /C/ A,B|WRITE(*,*) A,B|END", "3.0 4.0/"
/* COMMON: array aliases scalars element by element */
call exact "common-array-scalars", -
  "PROGRAM T|INTEGER A(3)|COMMON /C/ A|A(2)=22|CALL S|END|" || -
  "SUBROUTINE S|INTEGER X,Y,Z|COMMON /C/ X,Y,Z|WRITE(*,*) X,Y,Z|END", "0 22 0/"
/* EQUIVALENCE with subscript offset */
call exact "equiv-offset", -
  "PROGRAM T|INTEGER A(3),B|EQUIVALENCE (A(2),B)|B=77|WRITE(*,*) A(1),A(2),A(3)|END", "0 77 0/"
/* EQUIVALENCE character/integer: bytes are the platform's */
call exact "equiv-char-int", -
  "PROGRAM T|INTEGER I|CHARACTER*4 C|EQUIVALENCE (I,C)|C='ABCD'|WRITE(*,*) I|END", "1094861636/"
/* DATA character constant in integer: its bit pattern */
call exact "data-char-int", -
  "PROGRAM T|INTEGER I|DATA I/'ABCD'/|WRITE(*,*) I|END", "1094861636/"
/* platform object: host chooses, engine reports */
e = .FtEngine~new
if e~platform~name \= "aix-power-be" then do
  fails = fails + 1; say "FAIL platform-default" e~platform~name
end
if e~platform~byteOrder \= "BIG" | e~platform~realForm \= "IEEE" then do
  fails = fails + 1; say "FAIL platform-fields"
end
/* s370: IBM hexadecimal float, EBCDIC character bytes.
   'ABCD' in EBCDIC is C1 C2 C3 C4, signed integer -1044200508. */
e2 = .FtEngine~new
e2~platform = .FtPlatform~named("s370")
r = e2~run("PROGRAM T|INTEGER I|CHARACTER*4 C|EQUIVALENCE (I,C)|C='ABCD'|WRITE(*,*) I|END"~changeStr("|", "0A"x))
got = r["output"]~changeStr("0A"x, "/")
if got \= "-1044200508/" then do
  fails = fails + 1; say "FAIL s370-ebcdic" r["outcome"] "["got"]" r["what"]
end
/* s370 real storage: 1.0 is 41100000 hex; equivalence sees it */
e3 = .FtEngine~new
e3~platform = .FtPlatform~named("s370")
r = e3~run("PROGRAM T|REAL X|INTEGER I|EQUIVALENCE (X,I)|X=1.0|WRITE(*,*) I|END"~changeStr("|", "0A"x))
got = r["output"]~changeStr("0A"x, "/")
if got \= "1091567616/" then do
  fails = fails + 1; say "FAIL s370-real" r["outcome"] "["got"]" r["what"]
end
/* aix real storage: 1.0 IEEE single is 3F800000 = 1065353216 */
call exact "aix-real-bytes", -
  "PROGRAM T|REAL X|INTEGER I|EQUIVALENCE (X,I)|X=1.0|WRITE(*,*) I|END", "1065353216/"
if fails = 0 then say "PASS v08"
else say "FAIL v08" fails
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
