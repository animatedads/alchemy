/* test_cli.rex - the command line pl1.rex: what it writes where, and --log. */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2), 29 December 2026.       */
signal on syntax name failed
parse source . . me
here = filespec("L", me)
pkg = here".."
fails = 0
tmp = value("TMPDIR", , "ENVIRONMENT")
if tmp == "" then tmp = "/tmp"
out = tmp"/pl1_cli_"random(100000, 999999)".out"
err = out".err"
cli = 'rexx "'pkg'/bin/pl1.rex"'
prog = '"'pkg'/tests/programs/size_return.pli"'

/* 1. --plain: the program's output on the output stream, the tool's lines on the error stream */
address system cli '--plain' prog '>' out '2>' err
call check "plain: exit code 1 for a refusal", rc = 1
o = charin(out, 1, chars(out))
call stream out, "C", "CLOSE"
e = charin(err, 1, chars(err))
call stream err, "C", "CLOSE"
call check "plain: the program's lines are on the output stream", o~pos("SIZE WAS RAISED") > 0
call check "plain: no line of the tool is on the output stream", o~pos("note:") = 0 & o~pos("pl1:") = 0
call check "plain: the note begins its line", (.endOfLine || e)~pos(.endOfLine"note: UNDEFINED_VALUE") > 0
call check "plain: the outcome begins its line", (.endOfLine || e)~pos(.endOfLine"pl1: REFUSED UNINITIALIZED") > 0

/* 2. the default: the same lines as log events (or with the time, where the framework is not there) */
address system cli prog '>' out '2>' err
call check "default: exit code 1 for a refusal", rc = 1
o = charin(out, 1, chars(out))
call stream out, "C", "CLOSE"
e = charin(err, 1, chars(err))
call stream err, "C", "CLOSE"
call check "default: the program's lines are on the output stream", o~pos("SIZE WAS RAISED") > 0
call check "default: no line of the tool is on the output stream", o~pos("note:") = 0 & o~pos("pl1:") = 0 & o~pos("oorexx_logging") = 0
call check "default: the note is there, behind a time or a log head", e~pos(" note: UNDEFINED_VALUE") > 0
call check "default: no line begins with note:", (.endOfLine || e)~pos(.endOfLine"note:") = 0
call check "default: the outcome is there", e~pos(" REFUSED UNINITIALIZED") > 0
if value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT") \== "" then,
  call check "default: the refusal is a WARN event", e~pos("WARN") > 0 & e~pos("INFO") > 0

/* 3. an option that is not known */
address system cli '--log' prog '>' out '2>' err
call check "--log is still taken", rc = 1
address system cli '--dialect zos' prog '>' out '2>' err
call check "an unknown option: exit code 2", rc = 2
o = charin(out, 1, chars(out))
call stream out, "C", "CLOSE"
call check "an unknown option: it is named", o~pos("--dialect") > 0
/* the interpreter put together with PlSlim.cls in place of PlSql, PlCics and PlDli: it runs a program, and refuses these by name */
dir = tmp"/pl1_slim_"random(100000, 999999)
made = .array~new
do d over .array~of(dir, dir"/src", dir"/bin")
  call SysMkDir d
end
call SysFileTree pkg"/src/*.cls", "FOUND.", "FO"
do i = 1 to found.0
  nm = filespec("N", found.i)
  made~append(dir"/src/"nm)
  if "PlSql.cls PlCics.cls PlDli.cls"~wordPos(nm) > 0 then do
    call lineout dir"/src/"nm, '::requires "PlSlim.cls"'
    call stream dir"/src/"nm, "C", "CLOSE"
  end
  else call SysFileCopy found.i, dir"/src/"nm
end
call SysFileCopy pkg"/bin/pl1.rex", dir"/bin/pl1.rex"
made~append(dir"/bin/pl1.rex")
src = dir"/p.pli"
made~append(src)
slim = 'REXX_PATH="'dir'/src" rexx "'dir'/bin/pl1.rex" --plain'
do one over .array~of("PUT LIST('RUNS');|RUNS", "EXEC SQL COMMIT;|REFUSED SQL", "EXEC CICS RETURN;|REFUSED CICS", "EXEC DLI TERM;|REFUSED DLI", "DCL PLITDLI ENTRY; CALL PLITDLI(1);|REFUSED DLI")
  parse var one stmt "|" want
  call SysFileDelete src
  call lineout src, " M: PROC OPTIONS(MAIN);" stmt "END M;"
  call stream src, "C", "CLOSE"
  address system slim src '>' out '2>&1'
  o = charin(out, 1, chars(out))
  call stream out, "C", "CLOSE"
  call check "slim:" stmt, o~pos(want) > 0
end
do m over made
  call SysFileDelete m
end
do d over .array~of(dir"/src", dir"/bin", dir)
  call SysRmDir d
end

/* several sources linked together, members of %INCLUDE beside them and in a folder, the mark X'1A' at the end */
dir = tmp"/pl1_cli_"random(100000, 999999)
lib = dir"/lib"
call SysMkDir dir
call SysMkDir lib
call put dir"/main.pli", " M: PROC OPTIONS(MAIN);" || "0A"x || "  %INCLUDE BESIDE;" || "0A"x || "  DCL SUB ENTRY(FIXED BIN(31)) EXTERNAL;" || "0A"x || "  CALL SUB(N); PUT SKIP LIST('MAIN', N);" || "0A"x || " END M;" || "0A1A"x
call put dir"/sub.pli", "*PROCESS NOT('^');" || "0A"x || " SUB: PROC(K);" || "0A"x || "  DCL K FIXED BIN(31);" || "0A"x || "  %INCLUDE MYLIB(INLIB);" || "0A"x || "  K = K + L;" || "0A"x || " END SUB;" || "0A"x
call put dir"/beside.inc", "  DCL N FIXED BIN(31) INIT(4);" || "0A1A"x
call put lib"/INLIB", "  DCL L FIXED BIN(31) INIT(5);" || "0A"x
both = '"'dir'/main.pli" "'dir'/sub.pli"'
address system cli '--plain --zos --includelib "'lib'"' both '>' out '2>' err
call check "two sources: exit code 0", rc = 0
o = all(out)
call check "two sources: the second is called, both members are found", o~translate(" ", "0A"x)~space == "MAIN 9"
call put lib"/INLIB", "  DCL L FIXED BIN(31);" || "0A"x
address system cli '--plain --zos --includelib "'lib'"' both '>' out '2>' err
call check "two sources: a refusal names the line of its own file", rc = 1 & all(err)~pos("at line 5 of sub.pli:") > 0
address system cli '--plain --zos' both '>' out '2>' err
call check "a member that is in no folder is refused", all(err)~pos("%INCLUDE INLIB: no member") > 0
address system cli '--help >' out '2>' err
o = all(out)
call check "--help shows the options", o~pos("--includelib FOLDER") > 0 & o~pos("/*") = 0 & o~pos("--steps N") > 0
do m over .array~of(dir"/main.pli", dir"/sub.pli", dir"/beside.inc", lib"/INLIB")
  call SysFileDelete m
end
call SysRmDir lib
call SysRmDir dir

call SysFileDelete out
call SysFileDelete err

if fails = 0 then do
  call progress "PASS cli"
  exit 0
end
call progress "FAIL cli:" fails "checks"
exit 1

check: procedure expose fails
  use arg label, ok
  if \ok then do
    fails = fails + 1
    call progress "FAIL" label
  end
  return

put: procedure
  use arg file, text
  call SysFileDelete file
  call charout file, text
  call stream file, "C", "CLOSE"
  return

all: procedure
  use arg file
  text = charin(file, 1, max(1, chars(file)))
  call stream file, "C", "CLOSE"
  return text

failed:
  say "test_cli: failed, rc="rc "sigl="sigl "condition("condition("C")")" condition("D")
  exit 4

::requires "PlProgress.cls"
::requires "rexxutil" LIBRARY
