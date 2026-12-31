/* objc.rex -- run an Objective-C program of one file or several.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-25.
 *  Usage: rexx bin/objc.rex FILE|FOLDER .. [arc|mrc] [input=FILE] [clock=real|SECONDS|2026-12-29T09:30:00] [programs=standard] [hosts=NAME,ADDRESS,..;NAME,..] [web=FOLDER]
 *  programs=standard gives small programs written in ooRexx (echo, cat, sort, sh ..) for NSTask, popen and system; without it there are none.
 *  web=FOLDER: http://shop.example/a/b.txt is answered with FOLDER/shop.example/a/b.txt; without it a request fails as offline.
 *  input=- is standard input. The time is made up and the same in every run, unless clock= says where it begins (UTC), or asks for the real one.
 *  Of a single file, the headers it imports and their .m files are found beside it.
 *  The program's own output goes to standard output. Standard error takes what
 *  NSLog wrote and what the interpreter has to say. Exit 0 returned, 1 refused, 3 exception, 2 usage.
 */
parse arg rest
mode = ""; input = ""; start = ""; clock = .nil; programs = .nil; web = .nil; hosts = ""; files = .array~new
do w over rest~makeArray(" ")
  if w == "" then iterate
  if w~startsWith("input=") then do
    f = w~substr(7); if f == "-" then f = "/dev/stdin"; q = .stream~new(f); q~open("read binary")
    do while q~chars > 0; x = q~charin(, 65536); if x == "" then leave; input = input || x; end; q~close
  end
  else if w~startsWith("clock=") then do; w = w~substr(7); if w == "real" then clock = .OcHostClock~new; else if w~pos("T") > 0 then start = (.DateTime~fromIsoDate(w~left(19) || ".000000")~fullDate - .DateTime~new(1970, 1, 1)~fullDate) / 1000000; else start = w; end
  else if w == "programs=standard" then programs = .OcHostPrograms~new~~standard
  else if w~startsWith("web=") then web = .OcHostFolder~new(w~substr(5))
  else if w~startsWith("hosts=") then hosts = w~substr(7)~translate(" " || "0a"x, ",;")
  else if w == "arc" | w == "mrc" then mode = w
  else files~append(w)
end
if files~items = 0 then do; say "usage: rexx bin/objc.rex FILE|FOLDER .. [arc|mrc] [input=FILE] [clock=real|SECONDS|DATE] [programs=standard] [hosts=..] [web=FOLDER]"; exit 2; end
signal on syntax name none
source = gather(files)
signal off syntax
e = .OcEngine~new; e~input = input; e~clock = clock; e~clockStart = start; e~programs = programs; e~web = web; e~hosts = hosts; r = e~run(source, mode)
call charout , r["output"]
do l over r["log"]; .error~say("NSLog:" l); end
do n over r["notes"]; call tell "note   " n[1] at(n[2]) || ":", n[3]; end
if r["outcome"] == "RETURN" then do; call tell "return " r["value"], "(" || r["mode"] || "," r["steps"] "steps)"; exit 0; end
if r["outcome"] == "REFUSE" then do; call tell "refused" r["code"] at(r["line"]) || ":", r["what"]; exit 1; end
call tell "uncaught exception," at(r["line"]) || ":", r["what"]; exit 3
none: .error~say(condition("O")~message); exit 2
at: procedure expose source
  a = .OcProject~place(source, arg(1)); if a[1] == "" then return "line" arg(1); return a[1] "line" a[2]
tell: .error~say(arg(1) .OcProject~words(source, arg(2))); return
::requires "OcEngine.cls"
::requires "OcClock.cls"
::requires "OcHost.cls"
::requires "files.cls"
