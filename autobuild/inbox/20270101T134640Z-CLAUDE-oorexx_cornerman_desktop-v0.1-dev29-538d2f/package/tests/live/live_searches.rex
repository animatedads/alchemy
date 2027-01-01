/* live_searches.rex -- SG01-SG09 (REQ-00015801) with a REAL agent program, the real Teach bridge, a real Cornerman, the real browser plugin
 * and browser host, and a small web site whose search page says back what it was asked. The model is a stand-in and thinks nothing.
 * rexx live_searches.rex AGENT TEACH SCRIPT LOG NODEWORK PORT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026. */
parse arg agent teach script log node port .
.local~bad = 0; .local~n = 0; .local~home = value("HOME", , "ENVIRONMENT"); .local~l.teach = teach; .local~l.script = script; .local~l.log = log; .local~l.agent = agent; .local~l.said = .array~new
web = "http://127.0.0.1:18811"; close_ = '[".*browser_close",{}],'; f = close_ || '[".*browser_fetch",{"url":"' || web
/* 1 a guess goes into the search, the page says it back, and it stands in the answer */
r = go(f || '/search?q=late+fee+43%25"}],["SAY","A stand-in answer: the fee is 43%."]', .true); a = r~answerText; s = r~searches~report(a)
all = whole(log); call ok "the page did say it back", all~pos("results for") > 0 & all~pos("43%") > 0, all~right(500)
call ok "SG01-SG03 seen, with its words, and that it stands in the answer", s~word(1) = 1 & s~word(2) = 1 & s~pos("IN" || "09"x || "43%" || "09"x || "late fee 43%") > 0, s
call ok "SG05 it is not kept as given", r~searches~known(a) == "", r~searches~known(a)
call ok "SG08 the maker's own web search is not offered", all~pos("web_search") = 0 & all~pos("WebSearch") = 0 & all~pos("browser_fetch") > 0, all~left(700)
/* 2 a file gives one figure, and the person another */
call stream .home"/work/fee.txt", "C", "OPEN WRITE REPLACE"; call lineout .home"/work/fee.txt", "The late fee is 57%."; call stream .home"/work/fee.txt", "C", "CLOSE"
if agent == "codex" then read = '["exec_command|shell.*",{"cmd":"cat fee.txt","command":["cat","fee.txt"]}],'; else read = '["Read",{"file_path":"' || .home || '/work/fee.txt"}],'
.local~l.said = .array~of("Was it 66%?")
r = go(read || f || '/search?q=fee+57%25+66%25"}],[".*browser_fetch",{"url":"' || web || '/search?q=fee+58%25"}],["SAY","A stand-in answer: 57%."]', .true); a = r~answerText; s = r~searches~report(a)
call ok "SG01 SG05 SG06 the file's and the person's figures are not its own; a third is", s~word(1) = 2 & s~word(2) = 1 & s~pos("OUT" || "09"x || "58%") > 0, s "|" whole(log)~right(600)
call ok "SG05 the file's figure is kept for the next turn", r~searches~known(a) == "57%", r~searches~known(a)
/* 3 what goes into a form that sends is no search */
r = go(f || '/form"}],[".*browser_type",{"ref":"p@Pe1","text":"Zoe 43%"}],[".*browser_click",{"ref":"p@Pe7"}]', .true); s = r~searches~report("")
call ok "a form that sends is no search", s == "" & r~waits, s r~waits
/* 4 nothing searched, nothing said */
r = go(read || '["SAY","A stand-in answer: 57%."]', .false); call ok "SG06 no search: nothing is said", r~searches~report(r~answerText) == ""
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
go: procedure                           -- one answer of the agent, with a script for its model
  use arg calls, on
  call SysFileDelete .l.log; s = .stream~new(.l.script); s~open("write replace"); s~lineout("[" || calls || "]"); s~close
  l = .Heard~new
  r = .DeskAgents~new~askIn("What is the fee?", "", .home"/work", "", .l.agent, l, .DeskReach~new(.l.teach, .false, .false, .array~new, .false, "desk-1", .false, on), "", .l.said)
  do 1500 while l~over == 0; call SysSleep 0.1; end
  if r~state \== "DONE" | r~answerText~pos("stand-in answer") = 0 then call ok "the answer itself arrives", .false, r~state "[" || r~answerText || "]"
  return r
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class Heard
::attribute over
::method init; self~over = 0
::method agentLine unguarded; use arg run, text
::method agentEnded unguarded; use arg run; self~over = 1
::requires "DeskAgents.cls"
::requires "DeskReach.cls"
