/* v0.7 regression: what the NIST FCVS judge forced.
   Architecture: Tom Dyer. Muse (Muse Spark 1.3).
   Six vendored FCVS programs (tests/fcvs/, NIST public
   domain via LLVM test-suite fcvs21_f95) must self-check
   PASS, plus the fixed-form cases the judge exposed. */
fails = 0
do name over .array~of("FM002", "FM006", "FM021", "FM026", "FM028", "FM034")
  path = "tests/fcvs/"name".f"
  src = charin(path, 1, chars(path))
  e = .FtEngine~new
  e~stepBudget = 2000000
  r = e~run(src)
  ok = r["outcome"] = "RETURN" & -
       (r["output"]~pos("0 ERRORS ENCOUNTERED") > 0 | -
        r["output"]~pos("0 TESTS FAILED") > 0)
  if \ok then do
    fails = fails + 1
    say "FAIL fcvs" name r["outcome"] r["what"]
  end
end
/* fixed-form comment cards, blanks, squeezed keywords */
call exact "comment-banner", "      PROGRAM T|C     THIS = (NOT CODE)|CX010 CONTROL CARD|      WRITE(*,*) 7|      END", "7/"
call exact "blanks-keyword", "      PROGRAM T|      DIM EN SION A(3)|      A(2)=5|      WRITE(*,*) A(2)|      END", "5.0/"
call exact "do-squeezed", "      PROGRAM T|      INTEGER I,S|      S=0|      DO10I=1,3|      S=S+I|   10 CONTINUE|      WRITE(*,*) S|      END", "6/"
call exact "unit-variable", "PROGRAM T|INTEGER U|U=6|WRITE(U,*) 9|END", "9/"
/* v0.8: the bit pattern is the platform's integer, not the
   characters: 'y   ' = 0x79202020 = 2032148512 */
call exact "data-character-numeric", "PROGRAM T|INTEGER A(2)|DATA A/'x','y'/|WRITE(*,*) A(2)|END", "2032148512/"
call exact "typed-function-fixed", "      PROGRAM T|      WRITE(*,*) FF(2)|      END|      INTEGER FUNCTION FF(N)|      INTEGER N|      FF=N*3|      RETURN|      END", "6/"
call exact "amod", "PROGRAM T|WRITE(*,*) AMOD(42.0,19.0)|END", "4.0/"
call exact "character-star1-array", "      PROGRAM T|      CHARACTER*1 A(3)|      A(2)='Q'|      WRITE(*,*) A(2)|      END", "Q/"
if fails = 0 then say "PASS v07"
else say "FAIL v07" fails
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
