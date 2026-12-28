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
