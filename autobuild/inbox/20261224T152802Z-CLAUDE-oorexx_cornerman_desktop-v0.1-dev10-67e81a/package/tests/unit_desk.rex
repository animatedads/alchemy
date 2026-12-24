/* unit_desk.rex -- the parts with no window. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse source . . me
here = filespec("location", me)
.local~n = 0; .local~bad = 0
tmp = SysTempFileName("/tmp/desk-unit-?????"); call SysMkDir tmp
/* CD09 */
s = .DeskStore~new(tmp"/home")
c = .DeskConversation~new("/tmp/a folder", "codex")
c~add(.DeskEntry~new("YOU", "line one" || "0a"x || "tab" || "09"x || "back\slash \n café"))
c~add(.DeskEntry~new("ANSWER", "done", "codex"))
call ok "CD09 saved", s~save(c)
d = .DeskStore~new(tmp"/home")~load(c~id)
call ok "CD09 read back whole", d~entries~items = 2 & d~entries[1]~text == c~entries[1]~text & d~folder == "/tmp/a folder" & d~agent == "codex" & d~title == c~title
call ok "CD09 saved again over itself, twice", s~save(c) & s~save(c) & s~load(c~id)~entries~items = 2
f = tmp"/home/conversations/"c~id".txt"
call SysFileMove f, f".old"
call ok "CD09 stopped in the middle of a save: the old one comes back", s~all~items = 1 & s~load(c~id)~entries~items = 2
call ok "CD09 title from the first words", c~title == "line one tab back\slash \n café"
old = .DeskConversation~new(, , "20200101000000000001"); old~add(.DeskEntry~new("YOU", "older", , "2020-01-01T00:00:00")); x = s~save(old)
call ok "CD09 newest first", s~all[1]~id == c~id & s~all~items = 2
f = tmp"/home/conversations/"c~id".txt"; t = charin(f, 1, chars(f)); call stream f, "C", "CLOSE"
st = .stream~new(f); st~open("write replace"); st~charout(t~left(t~length - 8)); st~close
call ok "CD09 a cut-off file is reported, not shown as whole", s~all~items = 1 & s~problems~items = 1
modes = .array~new; address system "stat -c %a '"tmp"/home' '"tmp"/home/conversations/20200101000000000001.txt'" with output using (modes)
call ok "CD09 only the owner can read it", modes~makeString("L", " ") == "700 600", modes~makeString("L", " ")
call ok "CD09 an id cannot name another file", refused(s, "../x")
/* a name of ours that the drawing surface has too replaces it without a word, and only the window shows that */
theirs = .set~new; root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT") || "/packages/oorexx_oodialog_designer_v0.77/src/"
do f over .array~of("OodSurface.cls", "OodSurfaceDlg.cls"); do m over namesIn(root || f); theirs~put(m); end; end
clash = ""
do f over .array~of("DeskApp.cls", "DeskPage.cls")
  do m over namesIn(here"../src/"f)
    if theirs~hasIndex(m) & wordPos(m, "INIT MOUSEUP MOUSEDOWN MOUSEMOVE WHEEL PAINT ATTACH SHOWSFOCUS TEXT") = 0 then clash = clash f":"m
  end
end
call ok "no name of the drawing surface is taken by accident", theirs~items > 20 & clash == "", theirs~items clash
/* CD05 */
g = .DeskGuard~new
call ok "CD05 plain task passes", \g~check("Fix the date bug in report.rex")["STOP"]
do p over .array~of("Email jane.smith@example.com|an email address", "NI number QQ123456C|a National Insurance number", "use sk-ant-api03-AAAABBBBCCCCDDDD1111222233334444|an access key", "Alice Jones was diagnosed with asthma|health details", "café: my password is hunter2|something about a password or key")
  parse var p t "|" want
  r = g~check(t)
  call ok "CD05 finds" want, r["STOP"] & r["FOUND"]~hasItem(want), r["FOUND"]~makeString("L", ",")
end
call ok "CD05 accents and curly quotes do not stop a plain task", \g~check("Rename café to “coffee” – please")["STOP"]
call ok "CD05 text it cannot read is not called clear", g~check("e4b8ade69687e4b8ade69687e4b8ade69687"x)["STOP"]
call ok "CD05 a word like task-list-of-many-things-here is no key", \g~check("open the task-list-of-many-things-here file")["STOP"]
/* CD06, CD07 */
t = .DeskTeach~new
call ok "CD07 no Teach: said, not shown as none", \t~read & t~state == "MISSING" & t~why \== ""
call script tmp"/broken", "#!/bin/sh" || "0a"x || "echo oops >&2; exit 3"
t = .DeskTeach~new(tmp"/broken")
call ok "CD07 a Teach that fails: its own words", \t~read & t~state == "FAILED" & t~why~pos("oops") > 0, t~why
call script tmp"/garbage", "#!/bin/sh" || "0a"x || "cat >/dev/null; echo '{""id"":1}'"
t = .DeskTeach~new(tmp"/garbage")
call ok "CD07 an unreadable answer is a failure", \t~read & t~state == "FAILED", t~why
real = value("DESK_TEACH", , "ENVIRONMENT")
if real == "" then say "NOT RUN CD06 with the real Teach client (set DESK_TEACH)"
else do
  t = .DeskTeach~new(real)
  call ok "CD06 the real Teach client answers", t~read("/tmp") & t~state == "READY", t~why
  say "     lessons" t~lessons~items "rules" t~keepOut~items "interests" t~interests~items
end
/* CD08 */
w = .DeskTools~new(g)
call ok "CD08 code: a trap", w~run("code", "x = 'a'(1)")~pos("Line 1") > 0
call ok "CD08 code: does not compile", w~run("code", "do i = 1 to 3")~left(20) == "# It does not compil"
trap = tmp"/trap.cls"; mark = tmp"/ran"
call script trap, "call lineout '"mark"', 'ran'"
nl = "0a"x
do code over .array~of("call lineout '"mark"', 'x'", "say 1" || nl || '::requires "'trap'"', "say 1;::requires '"trap"'", "say 1; ::requires '"trap"'", '::requires "'trap'"')
  x = w~run("code", code)
end
call ok "CD08 code: pasted code is never run, nor what it requires", \SysIsFile(mark)
call ok "CD08 code: the line of an error in a method", w~run("code", "say 1" || nl || "::method a" || nl || "return 1" || nl || "::method b" || nl || "x = (1")~pos("Line 5:") > 0
call ok "CD08 code: a resource is data", w~run("code", "say 1" || nl || "::resource r" || nl || "do do ( not rexx" || nl || "::END" || nl || "::method b" || nl || "return")~pos("It compiles") > 0
call ok "CD08 code: clean", w~run("code", "say 'hello'")~pos("None of the known traps") > 0
call ok "CD08 private never says safe", w~run("private", "hello")~pos("not a promise") > 0
call ok "CD08 english", w~run("english", "Ensure that the valve is closed prior to starting.")~pos("before") > 0
/* CD02-CD04, with a stand-in agent that speaks Claude Code's stream */
bin = tmp"/bin"; call SysMkDir bin
work = tmp"/my work"; call SysMkDir work
call value "PATH", bin":/usr/bin:/bin:"value("PATH", , "ENVIRONMENT"), "ENVIRONMENT"
a = .DeskAgents~new; a~setSetting("claude-code.program", bin"/claude")
call ok "CD04 a missing agent: what to do", asked(a, "hi", work, "", "claude-code")~pos("sign in") > 0
call script bin"/claude", .resources["FAKE"]~makeString("L", "0a"x)
l = .Hearer~new
r = a~askIn("What is here?", "The person:" || "0a"x || "earlier words", work, "- Never go into, read or list ~/diary", "claude-code", l)
call ok "CD02 it ends", r~waitEnd(20) & r~state == "DONE", r~state
call ok "CD02 the answer", r~outcome["STATUS"] == "answer" & r~answerText~pos("two files") > 0, r~outcome["STATUS"]
call ok "CD02 steps are heard as they happen", l~lines~toString~pos("Reads notes.txt") > 0
got = r~answerText
call ok "CD02 it ran in the person's folder", got~pos("PWD="work) > 0, got
sent = charin(work"/stdin.txt", 1, chars(work"/stdin.txt")); call stream work"/stdin.txt", "C", "CLOSE"
call ok "CD06 the rules go with the task", sent~pos("Never go into, read or list ~/diary") > 0
call ok "CD02 the conversation goes with the task", sent~pos("earlier words") > 0 & sent~pos("What is here?") > sent~pos("earlier words")
args = charin(work"/args.txt", 1, chars(work"/args.txt")); call stream work"/args.txt", "C", "CLOSE"
call ok "CD02 read-only tools only", args~pos("--tools Read,Grep,Glob") > 0 & args~pos("Edit") = 0 & args~pos("Bash") = 0, args
r = a~askIn("[slow]", "", work, "", "claude-code", l)
call SysSleep 1
call ok "CD03 a second ask is refused while one works", asked(a, "x", work, "", "claude-code")~pos("still working") > 0
call ok "CD03 stop", a~stop & r~state == "STOPPED"
call SysSleep 1.5
call ok "CD03 its processes are gone", .AgentProcesses~find(r~id)~items = 0
r = a~askIn("[signin]", "", work, "", "claude-code", l); x = r~waitEnd(20)
call ok "CD04 signed out: said, with the remedy", r~outcome["STATUS"] == "failed" & r~outcome["NOTES"]~toString~pos("sign in") > 0, r~outcome["NOTES"]~toString
address system "rm -rf '"tmp"'"
say .n "PASS," .bad "FAIL"
exit .bad > 0
ok: procedure
  use arg name, good, more = ""
  if good then do; .local~n = .n + 1; say "PASS" name; end
  else do; .local~bad = .bad + 1; say "FAIL" name "["more"]"; end
  return
refused: procedure
  use arg s, id
  signal on syntax name yes
  x = s~load(id)
  return .false
yes: return .true
asked: procedure
  use arg a, t, w, u, id
  signal on syntax name said
  r = a~askIn(t, "", w, u, id, .nil)
  return ""
said: return condition("A")[1]
script: procedure
  use arg f, t
  s = .stream~new(f); s~open("write replace"); s~charout(t || "0a"x); s~close
  address system "chmod 755 '"f"'"
  return
::class Hearer
::attribute lines
::method init
  expose lines
  lines = .array~new
::method agentLine unguarded
  expose lines
  use arg r, t
  lines~append(t)
::method agentEnded unguarded
::resource FAKE
#!/bin/sh
# a stand-in for Claude Code's stream; not the real program
echo "$@" > args.txt; cat > stdin.txt
if grep -q '\[signin\]' stdin.txt; then echo '{"type":"result","subtype":"error","is_error":true,"result":"Not logged in. Please run /login"}'; exit 0; fi
echo '{"type":"system","subtype":"init","model":"stand-in"}'
if grep -q '\[slow\]' stdin.txt; then sleep 60; fi
echo '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Read","input":{"file_path":"'"$PWD"'/notes.txt"}}]}}'
echo '{"type":"result","subtype":"success","is_error":false,"result":"There are two files. PWD='"$PWD"'","total_cost_usd":0.01}'
::END
::routine namesIn
  use arg file
  out = .array~new; s = .stream~new(file); s~open("read")
  do l over s~arrayIn; if wordPos(l~word(1)~lower, "::method ::attribute") > 0 then out~append(l~word(2)~upper~changeStr('"', "")); end
  s~close
  return out
::requires "DeskStore.cls"
::requires "DeskGuard.cls"
::requires "DeskTeach.cls"
::requires "DeskTools.cls"
::requires "DeskAgents.cls"
