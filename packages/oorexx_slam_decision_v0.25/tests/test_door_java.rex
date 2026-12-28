/* test_door_java.rex -- format java at the repair door, and two rules of
 * 22 December 2026.  Architecture: Tom Dyer.  Door: Claude (Opus 5.6), the Java
 * chat.  This test and the two rules: Claude (Fable 5.2).
 *  1. Format java. Without oorexx_slam_java, a JDK and BSF4ooRexx the door
 *     repairs layout only and says so: warning JAVA_NOT_CHECKED, hang_on
 *     UNCHECKED, valid 0, and check gives a reason. With them (RepairJava.cls
 *     on REXX_PATH) the compiler judges, and a wrong cast is repaired.
 *  2. A shell answer never rests on a path the context did not mention.
 */
fails = 0; n = 0
call check wordpos("java", .RepairSectors~formats) > 0, "java is a format"
bad = 'Public class A { int x = (int) "42"; }'
r = .RepairSectors~repair("java", bad)
if .RepairSectors~java == .nil then do
  codes = ""
  do e over r["warnings"]; codes = codes e["code"]; end
  call check wordpos("JAVA_NOT_CHECKED", codes) > 0, "no JDK: the warning says not checked"
  call check r["hang_on"] == "UNCHECKED" & r["valid"] = 0, "no JDK: hang_on UNCHECKED and not valid"
  call check .RepairSectors~check("java", bad) \== "", "no JDK: check does not say the text is right"
  mode = "(no JDK here: layout only)"
end
else do
  call check r["text"]~pos("Integer.parseInt") > 0 & r["hang_on"] == "", "with a JDK: the wrong cast is repaired"
  call check .RepairSectors~check("java", r["text"]) == "", "with a JDK: the repair compiles"
  mode = "(judged by the JDK compiler)"
end
/* CS02: Python's floor division, which v0.1 of the checker cut off */
if .RepairSectors~java \== .nil then do
  r = .RepairSectors~repair("java", "public class A { int f(int a, int b) { return a // b if b > 0 else 0" || "0a"x || "} }")
  call check r["text"]~pos("return a;") = 0 & r["hang_on"] == "AMBIGUOUS", "a // b in a class is not cut to return a:" r["hang_on"] r["text"]
end
/* the same guard for both languages, where a checker runs */
do f over .array~of("java", "csharp")
  j = .RepairSectors~java; if f == "csharp" then j = .RepairSectors~csharp; if j == .nil then iterate
  do x over .array~of("int c = a // b#AMBIGUOUS", "int c = a // b + 1#AMBIGUOUS", "int c = a // b if b > 0 else 0#AMBIGUOUS", "int c = a // the first one#", "int c = a; // b#", "int c = a // TODO#", "int c = a / b#")
    parse var x line "#" want; r = .RepairSectors~repair(f, "public class A {" || "0a"x || "  int f(int a, int b) {" || "0a"x || "    " || line || "0a"x || "    return c;" || "0a"x || "  }" || "0a"x || "}")
    call check r["hang_on"] == want, f line || ": hang_on" r["hang_on"] "want" want; if want == "AMBIGUOUS" then call check r["text"]~pos(line) > 0, f line || ": the text comes back as it was"
  end
end
/* CS01: format csharp, by the same rule */
cs = "class A { int x = (int) ""42""; }"
do f over .array~of("csharp", "c#", "cs")
  r = .RepairSectors~repair(f, cs)
  if .RepairSectors~csharp == .nil then do
    codes = ""; do e over r["warnings"]; codes = codes e["code"]; end
    call check wordpos("CSHARP_NOT_CHECKED", codes) > 0 & r["hang_on"] == "UNCHECKED" & r["valid"] = 0, f "without an SDK: not checked, and says so"
    call check .RepairSectors~check(f, cs) \== "", f "without an SDK: check does not say the text is right"
  end
  else do
    call check r["text"]~pos("int.Parse") > 0 & r["hang_on"] == "", f "with an SDK: the wrong cast is repaired:" r["text"]
    call check .RepairSectors~check(f, r["text"]) == "", f "with an SDK: the repair compiles"
  end
end
if .RepairSectors~csharp \== .nil then mode = mode "(C# judged by Roslyn)"; else mode = mode "(no .NET SDK here: C# layout only)"
call check .RepairSectors~repair("json", "{'a':1,}")["text"] == '{"a":1}', "the other formats are untouched"
/* a path the context does not mention */
here = filespec("location", .context~package~name)
skill = .ShellSkill~new(here || "../shell_intents.src")
row = .directory~new
row["context"] = "Linux with Bash 5.2 and GNU tools."
row["request"] = "test -f /tmp/zzz_unmentioned && echo yes || echo no"
row["question"] = "What does it print to stdout?"
row["options"] = .array~of("'yes\n'", "'no\n'", "''")
d = skill~decide(row)
call check d["pick"] = 0 & d["code"] == "CONTEXT_SILENT", "silent context: SLAM hangs on (" || d["code"] || ")"
row["context"] = "Linux with Bash 5.2 and GNU tools. /tmp/zzz_unmentioned does not exist."
d = skill~decide(row)
call check d["pick"] = 2, "the context says it is missing: no"
row["context"] = "Linux with Bash 5.2 and GNU tools. /tmp/zzz_unmentioned is a readable regular file."
d = skill~decide(row)
call check d["pick"] = 1, "the context says it is there: yes"
if fails = 0 then say "PASS test_door_java:" n "checks" mode
else say "FAIL test_door_java:" fails "of" n
exit (fails > 0)

check: procedure expose fails n
  use arg ok, what
  n = n + 1
  if \ok then do; fails = fails + 1; say "FAIL" what; end
  return

::requires "RepairSectors.cls"
::requires "ShellSkill.cls"
