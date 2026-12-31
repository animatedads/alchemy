/* programs.rex -- programs that start others, use pipes and ask for machines: tests/programs, each with the small programs of
 *  OcHost.cls. The output is the kept one; the recording, from memory and from its file, as a request and in a session gives
 *  the same without any program. "// refuse CODE" and "// notes CODE .." in the first line say what else has to be told.
 *  rexx tests/programs.rex [keep] writes the .expected files anew.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-30. */
parse arg keep; parse source . . me; here = me~left(me~lastPos("/")); n = 0; bad = 0; call SysFileTree here"programs/*.m", "f.", "FO"
do i = 1 to f.0
  src = file(f.i); name = f.i~substr(f.i~lastPos("/") + 1); hosts = "tomspc 192.168.1.5" || "0a"x || "server.example 10.0.0.7"; first = src~makeArray("0a"x)[1]; e = .OcEngine~new; e~keepJournal = .true; e~programs = .OcHostPrograms~new~~standard; e~hosts = hosts
  r = e~run(src); want = "RETURN"; if first~startsWith("// refuse ") then want = "REFUSE" first~word(3); got = r["outcome"]; if got == "REFUSE" then got = got r["code"]; call check name "ends", got, want
  out = r["output"]; do l over r["log"]; out = out || l || "0a"x; end; if keep == "keep" then do; call SysFileDelete f.i".expected"; call charout f.i".expected", out; call charout f.i".expected"; end; call check name "output", out, file(f.i".expected")
  if first~startsWith("// notes ") then do w over first~subWord(3)~makeArray(" "); hit = 0; do x over r["notes"]; if x[1] == w then hit = 1; end; call check name w, hit, 1; end
  do x over r["notes"]; if wordpos(x[1], "LEAK RETAIN_CYCLE NEVER_RUN DATA_RACE PROGRAM_ANSWERS") > 0 then call check name "told of", x[1] x[3], ""; end
  k = r["recording"]; call check name "again", k~confirm(.OcEngine~new), 1; call check name "from its file", .OcRecording~load(k~freeze)~confirm(.OcEngine~new), 1
  q = .OcRequest~new(src); q~hosts = hosts; if r~hasIndex("programs") then q~programAnswers = r["programs"]; a = .OcRecording~read(ocRun(q~string)); call check name "as a request", a~final["output"], r["output"]
  s = .OcSession~new(src); s~hosts = hosts; if r~hasIndex("programs") then s~programAnswers = r["programs"]; z = s~record; call check name "in a session", z["output"] z["steps"], r["output"] r["steps"]
end
/* a program of the host's own; answers for another run; the shell */
src = '#import <Foundation/Foundation.h>' || "0a"x || 'int main(void) { NSTask *t = [NSTask new]; NSPipe *p = [NSPipe pipe], *q = [NSPipe pipe]; t.launchPath = @"/opt/price"; t.arguments = @[ @"tea" ]; t.standardOutput = p; t.standardError = q; [t launch]; [t waitUntilExit]; printf("%s%s%d %d", [[[NSString alloc] initWithData:[p.fileHandleForReading readDataToEndOfFile] encoding:4] UTF8String], [[[NSString alloc] initWithData:[q.fileHandleForReading readDataToEndOfFile] encoding:4] UTF8String], t.terminationStatus, (int)t.terminationReason); return 0; }'
e = .OcEngine~new; e~programs = .OcHostPrograms~new~~add("/opt/price", "2.35 "); call check "a text", e~run(src)["output"], "2.35 0 1"
e = .OcEngine~new; e~programs = .OcHostPrograms~new~~add("/opt/price", .array~of(3, "", "no tea ")); call check "a status", e~run(src)["output"], "no tea 3 1"
e = .OcEngine~new; e~programs = .OcHostPrograms~new~~add("/opt/price", .Crash~new); r = e~run(src); call check "a crash, and its argument", r["output"], "tea 11 2"
e = .OcEngine~new; e~programAnswers = r["programs"]; r2 = e~run(src~changeStr("tea", "jam")); hit = 0; do x over r2["notes"]; if x[1] == "PROGRAM_ANSWERS" then hit = 1; end; call check "the answers of another run", hit r2["output"], 1 "/opt/price: nothing answers" || "0a"x || "127 1"
e = .OcEngine~new; r = e~run(src); hit = 0; do x over r["notes"]; if x[1] == "PROGRAMS" then hit = 1; end; call check "none", r["outcome"] hit, "EXCEPTION 1"
p = .OcHostPrograms~new~~standard; z = "0a"x
do t over .array~of("echo a  b 'c  d' ""e  $X"";a b c  d e  5"z, "echo ab|tr a-b x-y;xy"z, "true && echo 1 || echo 2;1"z, "false && echo 1 || echo 2;2"z, "echo b > f; echo a >> f; sort f;a"z"b"z, "printf x;", "Y=3; echo $Y$?;30"z, "cat < in.txt | head -1;one"z, "grep -v two in.txt;one"z"three"z, "echo ${X}y # no;5y"z, "wc -l in.txt;       3 in.txt"z, "tail -n 1 in.txt;three"z, "echo $(date);")
  parse var t line; k = line~lastPos(";"); want = line~substr(k + 1); line = line~left(k - 1); j = .directory~new; j["path"] = "/bin/sh"; j["arguments"] = .array~of("-c", line); j["environment"] = .stringTable~new; j["environment"]["X"] = 5; j["directory"] = "/home/user"; j["input"] = ""; j["files"] = .directory~new; j["files"]["/home/user/in.txt"] = "one"z"two"z"three"z
  call check "sh:" line, p~run(j)["output"], want
end
say (n - bad) "of" n "checks of programs and pipes right"; exit bad > 0
file: procedure
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
check:
  n = n + 1; if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3) "and got" arg(2); end; return
::class Crash
::method run
  use arg job; d = .directory~new; d["signal"] = 11; d["output"] = job["arguments"][1] || " "; return d
::requires "OcRun.cls"
::requires "OcHost.cls"
::requires "OcDebug.cls"
