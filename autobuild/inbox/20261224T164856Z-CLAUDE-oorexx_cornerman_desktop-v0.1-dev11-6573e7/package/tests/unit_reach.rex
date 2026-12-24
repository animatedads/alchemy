/* unit_reach.rex -- what an agent may reach: the command lines, the switches, the words of a step (REQ-00014829).
 * The real programs are run by live/live_agents.sh. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
.local~n = 0; .local~bad = 0; nl = "0a"x; none = .DeskReach~new
tmp = SysTempFileName("/tmp/desk-reach-?????"); call SysMkDir tmp
odd = tmp"/a 'b' ""c"" (d) [e] *"; call SysMkDir odd; call SysMkDir tmp"/plain"
/* programs that say only what a version or a help says */
call program tmp"/cl aude", 'echo "  --restricted  x"'
call program tmp"/oldclaude", 'echo "  --model x"'
call program tmp"/asks", 'read x; echo "--restricted"'
call time "R"; w = none~apply("claude-code", .array~of(tmp"/asks"))
call ok "AU04 a program that waits for an answer does not hold the app up", time("E") < 3
call program tmp"/codex", 'echo "codex-cli 0.180.0"'
call program tmp"/oldcodex", 'echo "codex-cli 0.150.2"'
call program tmp"/badcodex", 'echo "something else"'
/* AU04 */
w = none~apply("claude-code", .array~of(tmp"/cl aude", "-p"))
call ok "AU04 Claude Code: strict servers, restricted, no servers of ours", w~hasItem("--strict-mcp-config") & w~hasItem("--restricted") & \w~hasItem("--mcp-config") & \w~hasItem("--allowedTools") & \w~hasItem("--settings"), show(w)
w = none~apply("claude-code", .array~of(tmp"/oldclaude", "-p"))
call ok "AU04 an option that this version lacks is not given", \w~hasItem("--restricted") & w~hasItem("--strict-mcp-config"), show(w)
base = .array~of(tmp"/codex", "exec", "--json", "--sandbox", "read-only", "-")
w = none~apply("codex", base)
call ok "AU04 Codex: own settings left out, still read-only", w[3] == "--ignore-user-config" & w~hasItem("--sandbox") & w[w~items] == "-", show(w)
w = none~apply("gemini", .array~of("gemini", "-p"))
call ok "AU04 Gemini CLI: no server at all", w~hasItem("cornerman-allows-none"), show(w)
call ok "AU04 the words given in are not changed", base~items = 6
/* AU05, AU07 */
k = 0; teach = tmp"/teach"; call program teach, 'echo "cornerman_teach_client 0.1-dev18"'
do v over .array~of("cornerman_teach_client 0.1-dev17", "cornerman_teach_client 0.1-dev9", "usage: teach", "", "cornerman_teach_client 0.1-devx", "other 0.1-dev18")
  k = k + 1; f = tmp"/teach"k; call program f, 'echo "'v'"'
  x = .DeskReach~new(f, .true, .true)
  call ok "AU07 no decisions through a Teach that says <"v">", x~lessons & \x~decisions & show(x~apply("codex", base))~pos("bridge") = 0
end
call program tmp"/tnew", 'echo "cornerman_teach_client 0.2-dev1"'
call ok "AU07 a later one is taken", .DeskReach~limits(tmp"/tnew") & .DeskReach~limits(teach)
r = .DeskReach~new(teach, .true, .false)
w = r~apply("claude-code", .array~of(tmp"/cl aude")); s = show(w)
call ok "AU05 lessons only", s~pos("mcp__lessons__teach_for") > 0 & s~pos("decisions") = 0 & s~pos("teach_record") = 0, s
r = .DeskReach~new(teach, .false, .true)
s = show(r~apply("claude-code", .array~of(tmp"/cl aude")))
call ok "AU07 decisions only, with the bridge's own list and limit", s~pos('"--only","rules.endpoints,rules.describe,rules.call,rules.snippet","--calls","20"') > 0 & s~pos("lessons") = 0, s
call ok "AU07 no release, no hole, no publish", s~pos("release") + s~pos("hole") + s~pos("publish") = 0
s = show(r~apply("codex", base))
call ok "AU07 Codex: the same list", s~pos('"--calls","20"') > 0 & s~pos("mcp_servers.lessons") = 0, s
x = .DeskReach~new("", .true, .true)
call ok "AU05 no Teach on this computer: neither", \x~lessons & \x~decisions
x = .DeskReach~new(teach, .false, .false, .array~new, .true, "desk-1-0")
s = show(x~apply("claude-code", .array~of(tmp"/cl aude")))
call ok "SH02 reasoning: three tools, none that sends", s~pos('"--only","hold.check,hold.reframe,opinion.prepare","--calls","20"') > 0 & s~pos("mcp__hold__opinion_prepare") > 0 & s~pos("opinion_send") + s~pos("opinion.send") + s~pos("decisions") = 0, s
s = show(x~apply("codex", base))
call ok "SH02 Codex waits for its tools before the first turn", s~pos("mcp_servers.hold={") > 0 & s~pos("required=true") > 0, s
call ok "SH02 no reasoning through an old Teach", \.DeskReach~new(tmp"/teach1", .false, .false, .array~new, .true)~hold
call program tmp"/tlist", 'case "$1" in version) echo "cornerman_teach_client 0.1-dev18";; *) cat > /dev/null; echo ''{"id":2,"result":{"tools":[{"name": "hold.check"}]}}'';; esac'
x = .DeskReach~new(tmp"/tlist", .true, .true, .array~new, .true); y = x~settle
call ok "SH11 what Cornerman does not offer is given up, and said", x~hold & \x~decisions & x~lessons & y~pos("without your decisions.") > 0, y
call program tmp"/tdown", 'case "$1" in version) echo "cornerman_teach_client 0.1-dev18";; *) cat > /dev/null; echo ''{"id":2,"error":{"code":-32050}}'';; esac'
x = .DeskReach~new(tmp"/tdown", .true, .true, .array~new, .true); y = x~settle
call ok "SH11 not reached: neither, the lessons stay", \x~hold & \x~decisions & x~lessons & y~pos("cannot be reached") > 0 & y~pos("your decisions and Sleeper Hold") > 0, y
/* AU06 */
r = .DeskReach~new("", , , .array~of(odd, tmp"/not there"))
w = r~apply("claude-code", .array~of(tmp"/cl aude")); s = w[w~index("--settings") + 1]
call ok "AU06 Claude Code: signs that mean a pattern are escaped, twice in JSON", s~pos("(d") = 0 | s~pos("\\(d\\) \\[e\\] \\*/**)") > 0, s
call ok "AU06 a folder not there yet is locked too", s~pos("Read(/" || tmp || "/not there/**)") > 0, s
w = r~apply("codex", base); s = show(w)
call ok "AU06 Codex: the profile in place of the sandbox word", \w~hasItem("--sandbox") & w~hasItem('permissions.cornerman.extends=":read-only"'), s
call ok "AU06 Codex: [ and * escaped, quotes too", s~pos("""c\"" (d) [[]e] [*]""=""deny""") > 0, s
s = show(.DeskReach~new("", , , .array~of(tmp"/plain"))~apply("codex", .array~of(tmp"/oldcodex", "exec", "--sandbox", "read-only")))
call ok "AU06 a Codex too old for the lock keeps its sandbox", s~pos("--sandbox") > 0 & s~pos("permissions") = 0, s
address system "ln -s '"tmp"/plain' '"tmp"/alias'"
s = show(.DeskReach~new("", , , .array~of(tmp"/alias", tmp"/plain"))~apply("codex", base))
call ok "AU06 Codex: a link is locked by what it leads to, once", s~pos("/alias") = 0 & s~countStr('/plain"="deny"') = 1, s
call ok "AU06 which programs lock", .DeskReach~locks("claude-code") & .DeskReach~locks("codex", tmp"/codex") & \.DeskReach~locks("codex", tmp"/oldcodex") & \.DeskReach~locks("codex", tmp"/badcodex") & \.DeskReach~locks("codex", "") & \.DeskReach~locks("gemini", "x")
/* codex settings */
st = .stream~new(tmp"/config.toml"); st~open("write replace")
do l over .array~of("# mine", 'model = "gpt-5.6"', 'approval_policy = "never"', 'sandbox_mode = "danger-full-access"', "[mcp_servers.own]", 'command = "x"', "[model_providers.corp]", 'base_url = "https://a/v1"', "[profiles.z]", 'model = "no"'); st~lineout(l); end; st~close
s = codexKept(tmp"/config.toml")~makeString("L", "|")
call ok "AU04 only the person's model and provider are kept", s == 'model="gpt-5.6"|model_providers.corp.base_url="https://a/v1"', s
call ok "AU04 no config: nothing", codexKept(tmp"/none.toml")~items = 0
/* AU10: the switches are kept with the conversation */
st = .DeskStore~new(tmp"/home"); c = .DeskConversation~new("/tmp", "codex")
call ok "AU10 lessons on, decisions off, to begin with", c~lessons & \c~decisions
c~add(.DeskEntry~new("YOU", "x")); c~lessons = .false; c~decisions = .true; c~hold = .true; y = st~save(c); d = st~load(c~id)
call ok "AU10 kept", \d~lessons & d~decisions & d~hold
f = tmp"/home/conversations/"c~id".txt"; t = charin(f, 1, chars(f)); call stream f, "C", "CLOSE"
p = t~pos("uses"); q = t~pos(nl, p); o = .stream~new(f); o~open("write replace"); o~charout(t~left(p - 1) || t~substr(q + 1)); o~close
d = st~load(c~id)
call ok "AU10 a conversation from before: lessons on, decisions off", d~lessons & \d~decisions & \d~hold
/* the words of a step */
run = .DeskRun~new(.DeskAgents~new, .AgentJob~new("x", "", "", "ASK"), .array~new, .nil)
call ok "AU09 a run has a reach of nothing until it is given one", \run~reach~lessons & \run~reach~decisions
/* the model */
ag = .DeskAgents~new; list = ag~choices; s = ""; do x over list; s = s || x[3] || "|"; end
call ok "MD the choices, by name", s~pos("Claude Code, Haiku 5.5|") = 1 & s~pos("Claude Code, its own default|") > 0 & s~pos("Codex, its own default|") > 0, s
c = .DeskConversation~new("/tmp", "claude-code"); c~add(.DeskEntry~new("YOU", "x")); c~model = "claude-haiku-5-5"; y = st~save(c)
call ok "MD kept with the conversation", st~load(c~id)~model == "claude-haiku-5-5" & d~model == ""
/* what the real Claude Code said on 24 Dec 2026 when its maker's safeguards stopped it */
address system "mkdir '"tmp"/bin'"
call program tmp"/bin/claude", 'case "$*" in *--help*) echo "--restricted"; exit;; esac; echo "$*" >> ' || tmp || '/words; cat > /dev/null; echo ''{"type":"system","subtype":"init","model":"m"}''; echo ''{"type":"result","subtype":"success","is_error":true,"total_cost_usd":0.05,"result":"API Error: Opus 5.5\u0027s safeguards flagged this message. Details: `[reasoning_extraction]`"}''; exit 1'
call value "PATH", tmp"/bin:"value("PATH", , "ENVIRONMENT"), "ENVIRONMENT"
heard = .Quiet~new; ag = .DeskAgents~new; run = ag~askIn("x", "", "/tmp", "", "claude-code", heard, .DeskReach~new, "claude-haiku-5-5")
do 100 while \heard~over; call SysSleep .1; end
h2 = .Quiet~new; r2 = ag~askIn("x", "", "/tmp", "", "claude-code", h2); do 100 while \h2~over; call SysSleep .1; end
w = .stream~new(tmp"/words"); l = w~arrayIn; w~close
call ok "MD the chosen model is asked for, and none when none is chosen", l[1]~pos("--model claude-haiku-5-5") > 0 & l[2]~pos("--model") = 0, l[1]~right(200)
call ok "a maker's safeguards: said in words, not shown as an answer", run~state == "FAILED" & run~stoppedByMaker~pos("own thinking") > 0 & run~stoppedByMaker~pos("switch Sleeper Hold off") = 0, run~state run~stoppedByMaker run~answerText
run~reach = .DeskReach~new(teach, .false, .false, .array~new, .true); call ok "with the hold on it says what may help", run~stoppedByMaker~pos("switch Sleeper Hold off") > 0
/* the words that the agent is given ask for its answer and never for its thinking */
s = run~prompt~lower
call ok "nothing asks for its reasoning", s~pos("reasoning") = 0 & s~pos("chain of") = 0 & s~pos("step by step") = 0 & s~pos("nothing of your private thinking") > 0 & s~pos("give no address") > 0
call ok "AU06 ~ is the home folder", wholePath("~/x") == homeFolder() || "/x" & wholePath("/y") == "/y"
call ok "a line end in a name cannot end a setting", jsonText("a" || nl || 'b"') == '"a\nb\""'
address system "rm -r '"tmp"/home' '"tmp"/plain'"
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
show: procedure
  use arg w; return w~makeString("L", " ")
program: procedure
  use arg f, line
  s = .stream~new(f); s~open("write replace"); s~lineout("#!/bin/sh"); s~lineout(line); s~close
  address system "chmod 755 '"f"'"
  return
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(1500)~strip; end
  return
::class Quiet
::attribute over
::method init; self~over = .false
::method agentLine unguarded
::method agentEnded unguarded; self~over = .true
::requires "DeskStore.cls"
::requires "DeskAgents.cls"
