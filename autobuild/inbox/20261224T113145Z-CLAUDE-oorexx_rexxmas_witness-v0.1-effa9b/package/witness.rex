/* witness.rex -- run programs through gcc, clang and an interpreter.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  rexx witness.rex c|cpp HOME [options] [FILE ...]
 *    HOME        the interpreter's folder, the one that holds src
 *    FILE ...    programs; none: every kept case for c or cpp
 *    --random KIND FROM TO   KIND is INT, TYPED or PLAIN (TYPED without 1u)
 *    --kept      use the kept answers: no compiler is needed
 *    --keep      write the compilers' answers beside the programs
 *    --shrink    cut each wrong program down to the lines that matter
 *    --log FILE  write the progress to FILE as well
 *  Exit 0: nothing WRONG, MISSED or BROKE. 1: something is. 2: usage.
 */
parse source . . me
here = me~left(me~lastPos("/"))
args = .array~new; parse arg all
do while all \== ""
  all = all~strip("L")
  if all~left(1) == '"' then parse var all '"' w '"' all; else parse var all w all
  if w \== "" then args~append(w)
end
if args~items < 2 then signal usage
which = args[1]~lower; home = qualify(args[2])
if wordpos(which, "c cpp") = 0 then signal usage
files = .array~new; kept = .false; keep = .false; shrink = .false; logFile = ""; random = .nil; i = 3
do while i <= args~items
  select case args[i]
    when "--kept" then kept = .true
    when "--keep" then keep = .true
    when "--shrink" then shrink = .true
    when "--log" then do; i = i + 1; if i > args~items then signal usage; logFile = args[i]; end
    when "--random" then do
      if i + 3 > args~items then signal usage
      random = args~section(i + 1, 3); i = i + 3
      if wordpos(random[1]~upper, "INT TYPED PLAIN") = 0 | \random[2]~datatype("W") | \random[3]~datatype("W") then signal usage
    end
    otherwise files~append(qualify(args[i]))
  end
  i = i + 1
end
if random == .nil & files~items = 0 then do
  call SysFileTree here"cases/*."which, "f.", "FO"
  do j = 1 to f.0; files~append(f.j); end
end
files~sort
adapter = here"adapters/"which".rex"
tmp = SysTempFileName("/tmp/rexxmas-witness-?????"); run = .RwRun~new(tmp)
logging = .RwLogging~new(logFile); log = logging~loggerFor(run, "JUDGE")
results = .array~new
if random \== .nil then do s = random[2] to random[3]
  kind = random[1]~upper; g = kind; if kind == "PLAIN" then g = "TYPED"
  src = .RwGenerate~new(g, s, kind \== "PLAIN", which == "cpp")~program
  file = tmp"/"kind || s"."which; .RwRun~write(file, src)
  results~append(run~judge(log, kind s, run~native(file), adapter, home, file))
end
do file over files
  if kept then do
    n = .RwRun~kept(file".expected")
    if n == .nil then do; log~log(.Log~WARN, "no kept answer:" file); iterate; end
  end
  else n = run~native(file)
  if keep then .RwRun~keep(file".expected", n)
  results~append(run~judge(log, filespec("name", file), n, adapter, home, file))
end
count. = 0; bad = 0
do r over results
  v = r["verdict"]; count.v = count.v + 1
  if wordpos(v, "WRONG MISSED BROKE READ") = 0 then iterate
  if v \== "READ" then bad = bad + 1
  say v r["name"]; say "  " .RwRun~brief(v, r["native"], r["interpreter"])
  if shrink & \kept & wordpos(v, "WRONG MISSED") > 0 then do
    log~log(.Log~INFO, "cutting down" r["name"])
    do l over run~shrink(adapter, home, .RwRun~read(r["file"]), v, "."which)~makeArray; say "   " l; end
  end
end
line = results~items "programs:"
do v over .array~of("AGREE", "NAMED", "WRONG", "MISSED", "BROKE", "READ", "NOT_THERE", "NO_WITNESS")
  if count.v > 0 then line = line v count.v
end
say line
call SysFileTree tmp"/*", "f.", "FO"
do j = 1 to f.0; call SysFileDelete f.j; end
call SysRmDir tmp
logging~close
exit bad > 0
usage:
  do j = 5 to 18; say sourceline(j)~strip("L", " ")~strip("L", "*"); end
  exit 2
::requires "RwGenerate.cls"
::requires "RwWitness.cls"
