/* t17_host.rex -- Ringside's writer at a transaction under KICKS: examples/SHOP.kicks, ringside/shop.said, and senseless words.
   It is started by aos.sh, which knows the packages of AlchemyOS3xx:  AOS_PROGRAM=t17_host.rex sh aos.sh t17 VOLUMES WORK PACKAGE    (tests/run_all.rex does it)
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
numeric digits 20
parse arg . volumes work here .; .local~n = 0; .local~bad = 0; folder = SysTempFileName("/tmp/t17-??????"); call SysMkDir folder
d = .directory~new; d["name"] = "the customer transaction"; d["folder"] = folder; e = .directory~new; d["with"] = e; e["SCRIPT"] = here"/examples/SHOP.kicks"; e["AOS"] = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")"/alchemyos3xx"; e["VOLUMES"] = volumes; e["WORK"] = work
.local~w = .RsWriter~new(.RsHostTarget~new(d), .RsBook~new(d["name"], "Customers"))
s = .stream~new(here"/ringside/shop.said")~~open("read"); r = ""; refused = ""; over = ""; gaps = ""
do while s~lines > 0; l = s~lineIn; if l~strip == "" then iterate; a = .json~new~fromJSON(l); r = .w~call(a["tool"], a); if r~abbrev("REFUSED") then refused = refused r; if a["tool"] == "gaps" then gaps = r; if r~pos("2000000") > 0 then over = r; end; s~close
call check "nothing of shop.said is refused", refused == "", refused
call check "2000 typed over 1000 is 2000000 on a terminal, and the writer sees it", over \== ""
call check "6 of 6 proven, each from a fresh machine", r~pos("6 of 6 proven") = 1, r
call check "every key and field is in a task", gaps~pos("Nobody will miss") = 1, gaps
page = .RsPrint~new(.w~book, .RsHostSpeech~new(d))~markdown
do x over .array~of("On the empty screen, type `SHOP` and press **Enter**.", "press **Erase EOF**", "Press **PF6**.", "2000 whole pounds"); call check "the page has:" x, page~pos(x) > 0, page; end
call check "no name of the program's own is on the page", page~pos("CUSTNO") = 0 & page~pos("CLIMIT") = 0 & page~pos("HERC01") = 0, page
call says "TSO is not reached", "try", "NOT_THERE", "verb", "open", "value", "KSSF"
seed = random(1, 9999, 24); words = .array~of("", " ", "SHOP", "KSSF", "LOGOFF", "Customer number", "Name", "Credit limit", "Enter", "PF3", "F6", "PF24", "PF25", "PF0", "F1E1", "Ctrl+Alt+Del", "ESC", "Clear", "PA1", "42", "1042", "-1", "2000", "'", '"', "%1", "00"x, "ff"x, copies("x", 500), "C:\WINDOWS", "format c:")
steps = 0; signal on syntax name fell
do 150
  a = .directory~new; a["verb"] = word("open type press erase line", random(1, 5)); do f over .array~of("value", "label", "near", "at"); if random(1, 3) > 1 then a[f] = words[random(1, words~items)]; end
  ignore = .w~call("try", a); steps += 1
end
signal off syntax
fell: call check "150 calls of one who has only used Windows: each is answered", steps = 150, steps a["verb"] "value" a["value"] "label" a["label"]":" condition("O")~string
x = .w~call("check", .directory~new); call check "  and the machine still does the whole manual", x~pos("6 of 6 proven") = 1, x
address system "rm -rf '"folder"'"; say "t17:" .n "checks," .bad "wrong"; exit .bad > 0
says: a = .directory~new; do i = 4 to arg() by 2; a[arg(i)] = arg(i + 1); end; r = .w~call(arg(2), a); call check arg(1), r~abbrev("REFUSED") & r~pos(arg(3)) > 0, r; return
check: .local~n = .n + 1; if arg(2) then say "  ok   " arg(1); else do; .local~bad = .bad + 1; say "  WRONG" arg(1); if arg(3, "E") then say arg(3)~string~left(1500)~strip; end; return
::options digits 20
::requires "RsHostTarget.cls"
::requires "RsWriter.cls"
::requires "RsPrint.cls"
