/* v0.5 regression: MODULE/USE/CONTAINS and external libraries.
   Architecture: Tom Dyer. Tests: Muse (Muse Spark 1.3).
   A library is host ooRexx code the host explicitly registers;
   an interpreted program reaches nothing it was not given. */
fails = 0
call exact "mod-basic", "MODULE M|INTEGER :: N=41|CONTAINS|INTEGER FUNCTION NEXT()|N=N+1|NEXT=N|RETURN|END FUNCTION|END MODULE|PROGRAM T|USE M|WRITE(*,*) NEXT(),N|END", "42 42/"
call exact "mod-after-program", "PROGRAM T|USE M|WRITE(*,*) V|END|MODULE M|INTEGER :: V=7|END MODULE", "7/"
call exact "mod-shared", "MODULE M|INTEGER :: C=0|END MODULE|PROGRAM T|USE M|C=C+1|CALL S|WRITE(*,*) C|END|SUBROUTINE S|USE M|C=C+10|RETURN|END", "11/"
call exact "mod-only", "MODULE M|INTEGER :: A=1,B=2|END MODULE|PROGRAM T|USE M, ONLY: B|WRITE(*,*) B|END", "2/"
call exact "mod-rename", "MODULE M|INTEGER :: A=3|CONTAINS|INTEGER FUNCTION F()|F=A|RETURN|END FUNCTION|END MODULE|PROGRAM T|USE M, ONLY: X=>A, G=>F|WRITE(*,*) X,G()|END", "3 3/"
call exact "mod-private", "MODULE M|INTEGER :: A=1,B=2|PRIVATE :: B|END MODULE|PROGRAM T|USE M|WRITE(*,*) A|END", "1/"
call refuse "mod-private-use", "MODULE M|INTEGER :: B=2|PRIVATE :: B|END MODULE|PROGRAM T|USE M, ONLY: B|WRITE(*,*) B|END", "UNKNOWN_ENTITY"
call exact "mod-param", "MODULE M|REAL, PARAMETER :: PI=3.5|END MODULE|PROGRAM T|USE M|WRITE(*,*) PI*2|END", "7.0/"
call exact "mod-array", "MODULE M|INTEGER :: A(3)|DATA A/1,2,3/|END MODULE|PROGRAM T|USE M|WRITE(*,*) SUM(A),A(2)|END", "6 2/"
call exact "mod-sibling", "MODULE M|CONTAINS|INTEGER FUNCTION F(X)|INTEGER X|F=G(X)+1|RETURN|END FUNCTION|INTEGER FUNCTION G(X)|INTEGER X|G=X*2|RETURN|END FUNCTION|END MODULE|PROGRAM T|USE M|WRITE(*,*) F(10)|END", "21/"
call exact "mod-uses-mod", "MODULE A|INTEGER :: V=5|END MODULE|MODULE B|USE A|INTEGER :: W=V+1|END MODULE|PROGRAM T|USE B|WRITE(*,*) W,V|END", "6 5/"
call exact "mod-sub", "MODULE M|INTEGER :: N=0|CONTAINS|SUBROUTINE BUMP(K)|INTEGER K|N=N+K|RETURN|END SUBROUTINE|END MODULE|PROGRAM T|USE M|CALL BUMP(5)|CALL BUMP(2)|WRITE(*,*) N|END", "7/"
call exact "mod-complex", "MODULE M|COMPLEX :: Z=(1.0,2.0)|END MODULE|PROGRAM T|USE M|WRITE(*,*) Z*Z|END", "(-3.0,4.0)/"
call exact "mod-iso-env", "PROGRAM T|USE ISO_FORTRAN_ENV|WRITE(*,*) OUTPUT_UNIT,INPUT_UNIT,ERROR_UNIT,REAL64|END", "6 5 0 8/"
call refuse "mod-unknown", "PROGRAM T|USE NOSUCH|WRITE(*,*) 1|END", "UNKNOWN_MODULE"
call refuse "mod-only-unknown", "MODULE M|INTEGER :: A=1|END MODULE|PROGRAM T|USE M, ONLY: QQQ|WRITE(*,*) A|END", "UNKNOWN_ENTITY"
call refuse "mod-decl-conflict", "MODULE M|INTEGER :: A=1|END MODULE|PROGRAM T|USE M|INTEGER :: A=9|WRITE(*,*) A|END", "DECL_CONFLICT"
call exact "mod-priv-attr", "MODULE M|INTEGER, PRIVATE :: B=2|INTEGER :: A=1|END MODULE|PROGRAM T|USE M|WRITE(*,*) A|END", "1/"
call exact "mod-default-private", "MODULE M|PRIVATE|INTEGER :: A=1|INTEGER, PUBLIC :: B=2|END MODULE|PROGRAM T|USE M|WRITE(*,*) B|END", "2/"
call exact "mod-shadow-local", "MODULE M|INTEGER :: N=1|CONTAINS|INTEGER FUNCTION F()|INTEGER :: N=99|F=N|RETURN|END FUNCTION|END MODULE|PROGRAM T|USE M|WRITE(*,*) F(),N|END", "99 1/"
call exact "mod-recursive", "MODULE M|CONTAINS|RECURSIVE INTEGER FUNCTION FIB(N) RESULT(R)|INTEGER N,R|IF(N.LT.2) THEN|R=N|ELSE|R=FIB(N-1)+FIB(N-2)|END IF|RETURN|END FUNCTION|END MODULE|PROGRAM T|USE M|WRITE(*,*) FIB(10)|END", "55/"
call refuse "contains-program", "PROGRAM T|WRITE(*,*) 1|CONTAINS|SUBROUTINE S|RETURN|END SUBROUTINE|END", "CONTAINS_NOT_HERE"
/* external libraries: registered by the host, used like a module */
call libexact "lib-mean", "PROGRAM T|USE STATS|REAL A(3)|A(1)=1.0|A(2)=2.0|A(3)=6.0|WRITE(*,*) MEAN(A)|END", "3.0/"
call libexact "lib-scale-copyback", "PROGRAM T|USE STATS|REAL A(2)|A(1)=1.5|A(2)=2.5|CALL SCALE(A,2.0)|WRITE(*,*) A(1),A(2)|END", "3.0 5.0/"
call libexact "lib-scalar-out", "PROGRAM T|USE STATS|INTEGER N|CALL COUNTED(4,N)|WRITE(*,*) N|END", "8/"
call libexact "lib-char", "PROGRAM T|USE STATS|WRITE(*,*) SHOUT('hi')|END", "HI!/"
call libexact "lib-convert-arg", "PROGRAM T|USE STATS|WRITE(*,*) TWICE(21)|END", "42.0/"
call libexact "lib-rename", "PROGRAM T|USE STATS, ONLY: M=>MEAN|REAL A(2)|A(1)=2.0|A(2)=4.0|WRITE(*,*) M(A)|END", "3.0/"
call librefuse "lib-unknown-proc", "PROGRAM T|USE STATS, ONLY: NOSUCH|WRITE(*,*) 1|END", "UNKNOWN_PROCEDURE"
call librefuse "lib-arity", "PROGRAM T|USE STATS|REAL A(2)|WRITE(*,*) MEAN(A,A)|END", "LIBRARY_ARG_COUNT"
call librefuse "lib-fault", "PROGRAM T|USE STATS|CALL BOOM|WRITE(*,*) 1|END", "LIBRARY_FAULT"
call refuse "lib-not-registered", "PROGRAM T|USE STATS|WRITE(*,*) 1|END", "UNKNOWN_MODULE"
if fails = 0 then say "PASS v05"
else say "FAIL v05" fails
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
refuse:
procedure expose fails
use arg name, body, wantWhat
src = body~changeStr("|", "0A"x)
r = .FtEngine~new~run(src)
if r["outcome"] \= "REFUSE" | r["what"]~abbrev(wantWhat) = 0 then do
  fails = fails + 1
  say "FAIL" name r["outcome"] r["what"] "want" wantWhat
end
return
libexact:
procedure expose fails
use arg name, body, want
src = body~changeStr("|", "0A"x)
e = .FtEngine~new
call registerStats e
r = e~run(src)
got = r["output"]~changeStr("0A"x, "/")
if r["outcome"] \= "RETURN" | got \= want then do
  fails = fails + 1
  say "FAIL" name r["outcome"] "["got"] want ["want"]" r["what"]
end
return
librefuse:
procedure expose fails
use arg name, body, wantWhat
src = body~changeStr("|", "0A"x)
e = .FtEngine~new
call registerStats e
r = e~run(src)
if r["outcome"] \= "REFUSE" | r["what"]~abbrev(wantWhat) = 0 then do
  fails = fails + 1
  say "FAIL" name r["outcome"] r["what"] "want" wantWhat
end
return
registerStats:
procedure
use arg e
lib = .FtLibrary~new("STATS", .StatsLib~new)
lib~function("MEAN", "REAL", .array~of("REAL ARRAY"), "mean")
lib~subroutine("SCALE", .array~of("REAL ARRAY", "REAL"), "scale")
lib~subroutine("COUNTED", .array~of("INTEGER", "INTEGER"), "counted")
lib~function("SHOUT", "CHARACTER", .array~of("CHARACTER"), "shout")
lib~function("TWICE", "REAL", .array~of("REAL"), "twice")
lib~subroutine("BOOM", .array~new, "boom")
e~registerLibrary(lib)
return
::class StatsLib public
::method mean
  use arg args
  a = args[1]
  total = 0
  do v over a
    total = total + v
  end
  return total / a~items
::method scale
  use arg args
  a = args[1]
  do i = 1 to a~items
    a[i] = a[i] * args[2]
  end
  return 0
::method counted
  use arg args
  args[2] = args[1] * 2
  return 0
::method shout
  use arg args
  return args[1]~translate || "!"
::method twice
  use arg args
  return args[1] * 2
::method boom
  raise syntax 98.999 additional ("bang")
::requires "FtEngine.cls"
::requires "FtLibrary.cls"
