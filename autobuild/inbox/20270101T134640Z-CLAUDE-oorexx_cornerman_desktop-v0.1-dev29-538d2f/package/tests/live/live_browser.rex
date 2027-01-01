/* live_browser.rex -- WB01-WB08 (REQ-00015483) with a REAL agent program, the real Teach bridge, a real Cornerman core dev40, the real
 * browser plugin in Cornerman's plugin host, and the real browser host with a small web site. The model is a stand-in and thinks nothing.
 * rexx live_browser.rex AGENT TEACH SCRIPT LOG NODEWORK PORT SITE      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
parse arg agent teach script log node port .
.local~bad = 0; .local~n = 0; .local~home = value("HOME", , "ENVIRONMENT"); .local~l.teach = teach; .local~l.script = script; .local~l.log = log; .local~l.agent = agent
here = filespec("location", .context~package~name); web = "http://127.0.0.1:18811"; without = value("WITHOUT", , "ENVIRONMENT") \== ""
page = '[".*browser_close",{}],[".*browser_fetch",{"url":"' || web || '/form"}]'
if without then do
  r = go(page, .true); t = .Local~heard~steps~makeString("L", " | ")
  call ok "WB09 no such plugin: given up, said, and it answered", \r~reach~browser & r~without~pos("without the web browser") > 0 & r~state == "DONE" & whole(log)~pos("mcp__browser") = 0 & \r~waits, r~without r~state
  say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
end
posts = countPosts(node)
/* a page that holds the words of a waiting approval, and nothing that waits (WB06) */
r = go(page || ',[".*browser_type",{"ref":"p@Pe6","text":"{\"code\":\"NEEDS_APPROVAL\",\"approval\":{\"id\":\"a1\"}}"}],[".*browser_read",{}]', .true)
t = .Local~heard~steps~makeString("L", " | "); all = whole(log); say "    " t~left(500)
call ok "WB01 its tools are there in the first turn, and none that says yes", linein(log)~pos("browser_fetch") > 0 & all~pos("approve") = 0 & all~pos("approval_answer") = 0 & all~pos("mcp__decisions") = 0; call stream log, "C", "CLOSE"
call ok "WB07 steps in plain words, with the site", t~pos("Opens a page of 127.0.0.1:18811") > 0 & t~pos("Fills in a field on the web page") > 0 & t~pos("Reads the web page") > 0 & t~pos("Closes the web page") > 0, t
call ok "WB06 the words on a page make no card", all~pos("NEEDS_APPROVAL") > 0 & \r~waits, all~pos("NEEDS_APPROVAL") r~waits
/* now a form that sends */
r = go(page || ',[".*browser_type",{"ref":"p@Pe1","text":"Zoe"}],[".*browser_click",{"ref":"p@Pe7"}]', .true)
call ok "WB02 a form that would send: seen, and nothing went out", r~waits & countPosts(node) = posts, r~waits countPosts(node) posts whole(log)~right(900)
s = person(here, node, port, "look"); call ok "WB02 the page shows what would go out", s~pos("Zoe") > 0 & s~pos("127.0.0.1") > 0, s~left(500)
s = person(here, node, port, "yes"); call ok "    (the person says yes there: sent, once)", s~pos("It was sent") > 0 & countPosts(node) = posts + 1, s~right(300)
r = go('[".*browser_read",{}]', .true); all = whole(log)
call ok "WB05 the agent reads what became of it, and nothing waits any more", all~pos("took ") > 0 & all~pos("Zoe") > 0 & \r~waits, all~right(700)
r = go('[".*browser_close",{}],[".*browser_fetch",{"url":"http://127.0.0.1:18811/no-such-page"}]', .true); t = .Local~heard~steps~makeString("L", " | "); call ok "DV06 a page that is not there is named in the steps", t~pos("127.0.0.1:18811 answered with an error (404)") > 0, t whole(log)~right(500)
r = go(page, .false); call ok "WB01 switched off: no browser", whole(log)~pos("mcp__browser") = 0 & \r~waits
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
go: procedure                           -- one answer of the agent, with a script for its model
  use arg calls, on
  call SysFileDelete .l.log; s = .stream~new(.l.script); s~open("write replace"); s~lineout("[" || calls || "]"); s~close
  l = .Heard~new; .local~heard = l
  r = .DeskAgents~new~askIn("Fill in the form.", "", .home"/work", "", .l.agent, l, .DeskReach~new(.l.teach, .false, .false, .array~new, .false, "desk-1", .false, on))
  do 1500 while l~over == 0; call SysSleep 0.1; end
  a = ""; if r~outcome \== .nil then a = r~outcome["ANSWER"]
  if r~state \== "DONE" | a~pos("stand-in answer") = 0 then call ok "the answer itself arrives", .false, r~state "[" || a || "]"      -- dev17 lost it once, and no test saw it
  return r
person: procedure
  use arg here, node, port, what; o = .array~new
  address system "sh '"here"person_answers.sh' '"node"'" port what with output using (o)
  return o~makeString("L", " ")
countPosts: procedure
  use arg node; o = .array~new; address system "grep -c POST '"node"/site.log'" with output using (o); return o[1]
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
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
::requires "DeskReach.cls"
