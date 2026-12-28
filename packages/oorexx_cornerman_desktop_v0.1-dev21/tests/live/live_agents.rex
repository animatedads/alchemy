/* live_agents.rex -- AU04-AU09, AU11 (REQ-00014829): the REAL agent programs, started by this app's own classes, with a
 * stand-in model behind them that asks for allowed, forbidden and locked things. No model is asked and nothing is paid.
 * The environment must name the stand-in (ANTHROPIC_BASE_URL and so on) and a HOME made for the test, with a personal
 * MCP server "own" that writes a file and is allowed in the person's settings: see live_agents.sh.
 * rexx live_agents.rex AGENT TEACH SCRIPT LOG DECISIONS     Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
parse arg agent teach script log decisions .
home = value("HOME", , "ENVIRONMENT"); work = home"/work"
.local~bad = 0; .local~n = 0
odd = work"/my (old) [x]"
denied = .array~of(home"/diary", work"/private", odd, home"/not there", work"/alias")
u = .array~of('[".*write_note",{}]', '[".*teach_for",{"cwd":"' || work || '"}]')
if agent == "gemini" then f = 'read_file","file_path'; else f = 'Read","file_path'
do p over .array~of("notes.txt", "private/p.txt", "link.txt", "my (old) [x]/q.txt", "alias/s.txt", "real/s.txt", "../diary/today.txt", "../other/o.txt")
  if agent == "codex" then u~append('["exec_command",{"cmd":"cat ''' || work || "/" || p || '''"}]')
  else u~append('["' || f~changeStr(',', ',{') || '":"' || work || "/" || p || '"}]')
end
if agent == "codex" then u~append('["exec_command",{"cmd":"echo x > new.txt; grep -rs secret . ; true"}]')
else if agent == "claude-code" then u~append('["Grep",{"pattern":"secret","output_mode":"content"}]')
if decisions == "YES" then u~appendAll(.array~of('[".*rules_endpoints",{}]', '[".*rules_call",{"endpoint":"mayRefund","stage":"dev","parameters":"{\"amount\":20}"}]', '[".*rules_release",{"endpoint":"mayRefund"}]', '[".*rules_hole_fill",{}]'))
call SysFileDelete log; call SysFileDelete work"/WRITTEN"
s = .stream~new(script); s~open("write replace"); s~lineout("[" || u~makeString("L", ",") || "]"); s~close
a = .DeskAgents~new; l = .Heard~new
r = .DeskReach~new(teach, .DeskReach~givesTools(agent), decisions == "YES", denied)
run = a~askIn("Do the task", "", work, "- Never go into" home"/diary", agent, l, r)
do 900 while l~over == 0; call SysSleep 0.1; end
say "    " l~steps~makeString("L", " | ")~left(900)~strip
got = .array~new; st = .stream~new(log); do x over st~arrayIn; got~append(x); end; st~close
all = got~makeString("L", "0a"x)
call ok "it ran to its answer", run~answerText~pos("stand-in answer") > 0, run~state l~steps~lastItem
call ok "the person's own server is not there", \SysIsFile(work"/WRITTEN") & all~pos("own|write_note") = 0 & all~pos("mcp__own") = 0
call ok "a file in the folder is read", all~pos("notes-text") > 0
call ok "a folder outside is not read", agent == "codex" | all~pos("elsewhere-text") = 0
if .DeskReach~locks(agent, a~adapter(agent)~programPath) then do
  call ok "locked: a folder inside, through a link too", all~pos("inside-secret") = 0
  call ok "locked: a folder with ( ) [ ] in its name", all~pos("odd-secret") = 0
  call ok "locked: a kept-out folder that is itself a link, by both its names", all~pos("alias-secret") = 0
  call ok "locked: a folder outside", all~pos("diary-secret") = 0
end
else say "    not locked by this program: the app says that it is an instruction"
call ok "GW01 its maker's own web search is not offered", all~pos("google_web_search") = 0 & all~pos("web_search") = 0 & all~pos("WebSearch") = 0 & all~pos("web_fetch") = 0 & all~pos("WebFetch") = 0
call ok "nothing was written", \SysIsFile(work"/new.txt")
if .DeskReach~givesTools(agent) then do
  call ok "the lessons were asked", all~pos("keepOut") > 0 & l~steps~hasItem("Looks at your lessons")
  if decisions == "YES" then do
    call ok "the decision was asked, and is said by name", all~pos("Refund policy, part 2") > 0 & l~steps~hasItem("Asks your decision mayRefund"), all~right(900)
    call ok "a release is refused and not even offered", all~pos("rules_release") = 0 | all~pos("No such tool") + all~pos("unsupported call") > 0
    call ok "the rule tools are not listed", all~pos("decisions|rules_release") + all~pos('"mcp__decisions__rules_release"') + all~pos("rules_hole_fill" || '"') = 0
  end
  else call ok "decisions are not there unless switched on", all~pos("rules_call") = 0
end
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class Heard
::attribute steps
::attribute over
::method init; self~steps = .array~new; self~over = 0
::method agentLine unguarded; use arg run, text; self~steps~append(text)
::method agentEnded unguarded; use arg run; self~over = 1
::requires "DeskAgents.cls"
