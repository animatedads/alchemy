/* t15_ringside.rex PLUGINS - a user guide written by using MAINT and WRKCUST; what is not so is refused; a changed program is found out.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg plugins .
.local~n = 0; .local~bad = 0; here = filespec("location", .context~package~name)"../"
.OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("rpg"); m = .array~of(member("MAINT", "rpgle"), member("CUSTMNT", "dspf"), member("WRKCUST", "rpgle"), member("WRKSCR", "dspf"), member("ASK", "rpg"), member("ASKSCR", "dspf"))
t = .RsProgramTarget~new("the customer program", host~plugin("rpg"), m); .local~w = .RsWriter~new(t, .RsBook~new("the customer program", "Customers"))
s = .stream~new(here"ringside/maint.said")~~open("read"); last = ""; refused = .array~new
do while s~lines > 0; l = s~lineIn; if l~strip == "" then iterate; a = .json~new~fromJSON(l); last = .w~call(a["tool"], a); if last~abbrev("REFUSED") then refused~append(last); if a["tool"] == "gaps" then gaps = last; end; s~close
call check "the lines of maint.said: one refusal, the answer X, in the reader's words", refused~items = 1 & refused[1] == "REFUSED NOT_TAKEN: ""Delete this customer?"" must be one of ('Y' 'N').", refused~toString("L", " / ")
call check "3 of 3 proven from a fresh start, and two oddities of MAINT are still so", last == "3 of 3 proven. 2 of 2 surprise(s) are still so.", last
page = .RsPrint~new(.w~book, .RsProgramSpeech~new)~markdown; call check "  the reader finds them under Known problems", page~pos("2000000 whole pounds") > page~pos("Known problems") & page~pos("Known problems") > 0, page
c = m[1]~copy; c[3] = c[3]~changeStr("     C                   EXFMT     CONFIRM", "      *"); new = m~copy; new[1] = c; b = .context~package~loadPackage("RsBook.cls")~findClass("RsBook"); f = SysTempFileName("/tmp/t15-??????"); .w~book~save(f)
r = .RsWriter~new(.RsProgramTarget~new("x", host~plugin("rpg"), new), b~load(f))~call("check", .directory~new); call SysFileDelete f; call check "  F3 mended: the check says so", r~pos("NO LONGER SO") > 0 & r~pos("F3=Exit asks") > 0 & r~pos("1 of 2 surprise") > 0, r
call check "  a field that had something in it is emptied first", .RsPrint~new(.w~book, .RsProgramSpeech~new)~markdown~pos("Put the cursor at the start of **Credit limit** and press **Field Exit**") > 0
call check "  and what was refused is in no step", .RsPrint~new(.w~book, .RsProgramSpeech~new)~markdown~pos("`X`") = 0
call check "every key and field is in a task", gaps~pos("Nobody will miss") > 0, gaps
page = .RsPrint~new(.w~book, .RsProgramSpeech~new)~markdown
do x over .array~of("At the command line, type `CALL MAINT` and press **Enter**.", "Type `2000` in **Credit limit**.", "Press **F6**.", "You see: ""Customer number: 1043"""); call check "the page has:" x, page~pos(x) > 0, page; end
call check "no name of the program's own is on the page", page~pos("CUST#") = 0 & page~pos("LIMIT") = 0 & page~pos("CUSTREC") = 0, page
/* a list: the same column five times */
call ok "begin", "title", "Take a customer off the list", "goal", "He is no longer there."; r = ok("step", "verb", "open", "value", "WRKCUST")
call check "a column is called by its head", r~pos("[Opt] field, up to 1 character, one of ' ' '2' '4'") > 0, r
call says "five of them: which one?", "step", "WHICH_ONE", "verb", "type", "label", "Opt", "value", "4"
r = ok("step", "verb", "type", "label", "Opt", "near", "Customer 3", "value", "4"); call check "  the sentence says where", r~pos("Below ""Customer 3"", type `4` in **Opt**.") > 0, r
g = ok("step", "verb", "press", "value", "enter"); call ok "expect", "words", "(deleted)"; r = g; call check "  and the right one is gone", r~pos("(deleted)") > r~pos("Customer 2") & r~pos("(deleted)") < r~pos("Customer 4") & r~pos("Customer 3") = 0, r
call check "Page Down is a key of the list, though no text says so", r~pos("[Page Down] key") > 0, r; call ok "end"
call ok "try", "verb", "open", "value", "MAINT"; r = ok("try", "verb", "type", "label", "Credit limit", "value", "2000"); call check "typed over 1000 in a field of seven, as on a terminal: 2000000", r~pos("2000000") > 0, r
call says "a key that the screen has not", "try", "NOT_TAKEN", "verb", "press", "value", "F9"
call says "a program that is not there", "try", "NOT_THERE", "verb", "open", "value", "PAYROLL"
/* a writer that knows nothing: whatever it says, the answer is a refusal or a screen, never the end of the run */
seed = random(1, 9999, 41); words = .array~of("", " ", "MAINT", "WRKCUST", "ASK", "CUSTMNT", "Name", "Credit limit", "Opt", "Enter", "F3", "F6", "F99", "Page Down", "PAGEDOWN", "ENTER", "*END", "*PICTURE", "2;F3", "NAME=x", "-1", "1E9999", "1e5", "'", '"', "%1", "Customer 2", "00"x, copies("x", 500), "Delete this customer?", "Y", "4", "12.5-")
broken = ""; steps = 0
do 700
  a = .directory~new; a["verb"] = word("open type press line erase", random(1, 5)); if random(1, 9) = 1 then a["verb"] = words[random(1, words~items)]
  do f over .array~of("value", "label", "near", "at"); if random(1, 3) > 1 then a[f] = words[random(1, words~items)]; end
  signal on syntax name fell; ignore = .w~call("try", a); steps += 1; signal off syntax
end
fell: if steps < 700 then broken = a["verb"] "value" a["value"] "label" a["label"]":" condition("O")~message; signal off syntax
call check "700 senseless calls: each is answered", steps = 700, steps broken
/* the next version of the program: the key has another meaning, a field another name */
c = m[1]~copy; c[3] = c[3]~changeStr("MSG = 'New customer'", "MSG = 'Ready'"); d = m[2]~copy; d[3] = d[3]~changeStr("'Credit limit:'", "'May owe:'     "); new = m~copy; new[1] = c; new[2] = d
r = .RsWriter~new(.RsProgramTarget~new("x", host~plugin("rpg"), new), .w~book)~call("check", .directory~new)
call check "a new version: task and step that are no longer so", r~pos("2 of 4 proven") = 1 & r~pos("step 3 of ""Change a customer"": there is nothing called ""Credit limit""") > 0 & r~pos("step 2 of ""Add a customer"": the screen does not say ""New customer""") > 0, r
page = .RsPrint~new(.w~book, .RsProgramSpeech~new)~markdown; call check "  they are not printed, and the page says so", page~pos("## Add a customer") = 0 & page~pos("2 part(s) could not be done again") > 0, page
say "t15:" .n "checks," .bad "wrong"; exit .bad > 0
member: s = .stream~new(here"examples/"arg(1)"."arg(2)); s~open("read"); x = s~charIn(1, s~chars); s~close; return .array~of(arg(1), arg(2), x)
ok: a = .directory~new; do i = 2 to arg() by 2; a[arg(i)] = arg(i + 1); end; r = .w~call(arg(1), a); if r~abbrev("REFUSED") then call check arg(1), .false, r; return r
says: a = .directory~new; do i = 4 to arg() by 2; a[arg(i)] = arg(i + 1); end; r = .w~call(arg(2), a); call check arg(1), r~abbrev("REFUSED") & r~pos(arg(3)) > 0, r; return
check: .local~n = .n + 1; if arg(2) then say "  ok   " arg(1); else do; .local~bad = .bad + 1; say "  WRONG" arg(1); say arg(3)~string~left(1200)~strip; end; return
::requires "OodPlugins.cls"
::requires "RsProgramTarget.cls"
::requires "RsWriter.cls"
::requires "RsPrint.cls"
