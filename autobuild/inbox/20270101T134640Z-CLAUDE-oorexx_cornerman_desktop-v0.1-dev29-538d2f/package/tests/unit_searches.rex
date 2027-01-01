/* unit_searches.rex -- whose figure stood in a search? With no window and no agent (SG01-SG10, REQ-00015801).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026. */
.local~n = 0; .local~bad = 0; nl = "0a"x
gov = "https://www.gov.uk/search?q="
s = seen("What is the personal allowance?"); call open_ s, "1", gov"personal+allowance+12%2C570"; call page s, "1", gov"personal+allowance+12%2C570", "Results for 12,570|The allowance is £12,570"
r = s~report("It is £12,570."); call ok "SG01 SG03 a guess in an address, said back by the page", r~word(1) = 1 & r~word(2) = 1, r
call ok "SG02 its words, its figure, and that the answer has it", r~pos("ADDRESS" || "09"x) > 0 & r~pos("personal allowance 12,570") > 0, r
call ok "SG05 a figure of its own is not kept as given", s~known("It is 12,570 or 40%.") == "", s~known("It is 12,570 or 40%.")
s = seen("Is the allowance £12,570?"); call open_ s, "1", gov"allowance+%C2%A312%2C570"; call ok "SG05 the person said it", s~report("")~word(2) = 0, s~report("")
s = seen("And now?", "The rate was 43% once"); call open_ s, "1", gov"rate+43%25"; call ok "SG05 the person said it earlier", s~report("")~word(2) = 0
s = seen("What is VAT?"); call open_ s, "1", "https://www.gov.uk/vat"; call page s, "1", "https://www.gov.uk/vat", "The standard rate is 20%|From £90,000 you register"
call open_ s, "2", gov"vat+20%25+90%2C000"; r = s~report("20% it is"); call ok "SG06 figures that a page had shown", r~word(1) = 1 & r~word(2) = 0 & r~makeArray(nl)~items = 1, r
call ok "SG05 figures of the answer that a page had shown are kept for the next turn", s~known("It is 20%, not 43%.") == "20%", s~known("It is 20%, not 43%.")
s = seen("What is VAT?"); call open_ s, "1", gov"vat+43%25"; call open_ s, "2", gov"vat+43%25+rate"; call page s, "1", gov"vat+43%25", "It was 43% in 1999"; call open_ s, "3", gov"43%25"
call ok "SG04 two at once, and again after the page said it back", s~report("")~word(2) = 3, s~report("")
s = seen("x"); call open_ s, "1", "https://a.example/list"; call page s, "1", "https://a.example/list", "Go on", "https://a.example/p?q=top+57+things"; call open_ s, "2", "https://a.example/p?q=top+57+things"
call ok "a link that a page gave is no search", s~report("") == "", s~report("")
call open_ s, "3", "https://a.example/item?id=57123"; call ok "nor is a number that names a page", s~report("") == "", s~report("")
/* typed */
s = seen("x"); call use_ s, "1", "browser_type", '{"ref":"p1e2","text":"vat 43%"}'; call page s, "1", "https://a.example/", "typed"
call ok "typed into a field, and nothing came of it: no search", s~report("") == ""
call use_ s, "2", "browser_submit", '{"ref":"p1e2"}'; call page s, "2", "https://a.example/find?q=vat+43%25", "none"; r = s~report(""); call ok "a page answered to it: a search", r~word(1) = 1 & r~word(2) = 1 & r~pos("FIELD") > 0, r
s = seen("x"); call use_ s, "1", "browser_show", '{"fetch":"f1","show":"43%"}'; call page s, "1", "https://a.example/", "nothing"; r = s~report(""); call ok "looked for on a page", r~pos("LOOK" || "09"x || "OUT") > 0, r
s = seen("x"); call open_ s, "1", gov"vat+43%25"; call result s, "1", '{\"code\":\"REFUSED\"}'; call ok "refused: nothing was searched", s~report("") == "", s~report("")
/* files and other tools */
s = seen("x"); call tool s, "1", "Read", '{"file_path":"/w/a.txt"}'; call result s, "1", '     1\tFee 43%\n    57\tEnd'; call open_ s, "2", gov"fee+43%25"; call open_ s, "3", gov"top+57"
r = s~report(""); call ok "SG01 a file gave it; the number of its line did not", r~word(1) = 2 & r~word(2) = 1 & r~pos("57") > 0, r
s = seen("x"); call tool s, "1", "mcp__branches__branches_note", '{"text":"I think 43%"}'; call result s, "1", '{\"code\":\"OK\",\"text\":\"I think 43%, and 77% from before\"}'; call open_ s, "2", gov"43%25"; call open_ s, "3", gov"77%25"
r = s~report(""); call ok "its own note, said back, gives nothing", r~word(2) = 1 & r~pos("43%") > 0 & r~pos("77%") = 0, r
/* days and years */
d = .DateTime~new; s = seen("x"); call open_ s, "1", gov || (date("N")~changeStr(" ", "+")) || "+news+2025"; call ok "SG09 today and a year alone are no guess", s~report("")~word(2) = 0, s~report("")
s = seen("x"); call open_ s, "1", gov"budget+3+March+2027"; call ok "SG09 another day is", s~report("")~word(2) = 1
/* Codex */
s = seen("x"); c = '{"type":"@T","item":{"id":"i1","type":"mcp_tool_call","server":"browser","tool":"browser_fetch","arguments":{"url":"' || gov || 'vat+43%25"}@R}}'
s~line(c~changeStr("@T", "item.started")~changeStr("@R", ',"result":null')); s~line(c~changeStr("@T", "item.completed")~changeStr("@R", ',"result":{"content":[],"structured_content":{"code":"OK","page":{"title":"T","url":"' || gov || 'vat+43%25"},"screen":"1: 43% and 20%"}}'))
call open_ s, "2", gov"20%25"; r = s~report("43%"); call ok "Codex: counted once, and what a page showed is given", r~word(1) = 2 & r~word(2) = 1 & r~pos("IN") > 0, r
s = seen("x"); s~line('{"type":"item.completed","item":{"id":"i0","type":"command_execution","command":"cat a","aggregated_output":"43% of it"}}'); call open_ s, "2", gov"43%25"; call ok "Codex: what a command showed", s~report("")~word(2) = 0
s = seen("x"); call open_ s, "1", gov"43%25"; s~line('{"type":"item.completed","item":{"id":"w1","type":"web_search","query":"vat 43%"}}'); call open_ s, "2", gov"77%25"
r = s~report(""); call ok "SG08 the maker's own search, and all after it, are not judged", r~subWord(1, 3) == "3 1 2", r
s = seen("x"); s~line('{"type":"tool_use","tool_name":"read_file","tool_id":"a","parameters":{}}'); s~line('{"type":"tool_result","tool_id":"a","status":"success","output":"Fee 43%"}'); x = s~known("43% and 44%")
s~line('{"type":"tool_use","tool_name":"google_web_search","tool_id":"b","parameters":{"query":"fee 44%"}}'); call ok "SG08 Gemini CLI: a file counts, its own search is not judged", x == "43%" & s~report("")~subWord(1, 3) == "1 0 1", x s~report("")
/* more than can be shown; odd lines; nothing hidden in the words */
s = seen("x"); do i = 11 to 22; call open_ s, i, gov"n+"i"%25"; end; r = s~report("Then 21% it is"); l = r~makeArray(nl); call ok "at most 8 are shown, the one of the answer first", l~items = 9 & l[1]~word(4) = 4 & l[2]~pos("21%") > 0, l[1] l[2]
s = seen("x"); do x over .array~of('{"type":"user"}', '{"type":"assistant","message":{"content":[7,{"type":"tool_use"}]}}', "{", '["type"]', '{"type":"item.completed"}', '{"type":"item.completed","item":{"type":"mcp_tool_call","server":"browser","tool":"browser_fetch","arguments":null,"result":null}}'); s~line(x); end
call page s, "none", "x", "y"; call ok "lines that are not in order break nothing", s~report("") == ""
s = seen("x"); call open_ s, "1", gov"a%E2%80%AEb+43%25%0Ac"; call ok "no unseen letters in what is shown", s~report("")~pos("e280ae"x) = 0 & s~report("")~makeArray(nl)~items = 2, s~report("")~c2x
/* kept */
tmp = SysTempFileName("/tmp/desk-sg-?????"); st = .DeskStore~new(tmp); c = .DeskConversation~new("/x"); c~add(.DeskEntry~new("YOU", "Is it 5%?")); c~add(.DeskEntry~new("ANSWER", "No, 43%")); c~add(.DeskEntry~new("GIVEN", "20%"nl"77"))
c~add(.DeskEntry~new("SEARCHES", r)); x = st~save(c); e = st~load(c~id); l = e~said; call ok "SG05 kept: the person's words and what was given, not the agent's", l~items = 2 & l[1] == "Is it 5%?" & l[2] == "20%"nl"77" & e~entries[4]~text == r & e~history~pos("77") = 0, l~items
address system "rm -rf '"tmp"'"
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
seen: procedure; o = .array~new; do i = 1 to arg(); o~append(arg(i)); end; return .DeskSearches~new(o)
tool: procedure; use arg s, id, name, input; s~line('{"type":"assistant","message":{"content":[{"type":"tool_use","id":"' || id || '","name":"' || name || '","input":' || input || '}]}}'); return
use_: procedure; use arg s, id, name, input; call tool s, id, "mcp__browser__"name, input; return
open_: procedure; use arg s, id, url; call use_ s, id, "browser_fetch", '{"url":"' || url || '"}'; return
result: procedure; use arg s, id, text; s~line('{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"' || id || '","content":[{"type":"text","text":"Written by strangers."},{"type":"text","text":"' || text || '"}]}]}}'); return
page: procedure
  use arg s, id, url, lines, link = ""
  t = ""; i = 0; do l over lines~makeArray("|"); i = i + 1; t = t || i || ": " || l || "\\n"; end
  e = ""; if link \== "" then e = ',\"elements\":[{\"ref\":\"e1\",\"label\":\"Go\",\"to\":\"' || link || '\"}]'
  call result s, id, '{\"code\":\"OK\",\"page\":{\"title\":\"T\",\"url\":\"' || url || '\"},\"screen\":\"' || t || '\"' || e || '}'; return
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::requires "DeskSearches.cls"
::requires "DeskStore.cls"
