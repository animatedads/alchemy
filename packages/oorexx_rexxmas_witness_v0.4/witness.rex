/* witness.rex -- run programs through gcc, clang and an interpreter.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  rexx witness.rex c|cpp|machine HOME [options] [FILE ...]
 *    c, cpp      an interpreter; machine: compiled C on oorexx_asm_machine
 *    HOME        the interpreter's folder, the one that holds src
 *    FILE ...    programs; none: every kept case for c or cpp
 *    --random KIND FROM TO   KIND is INT, TYPED or PLAIN (TYPED without 1u)
 *    --kept      use the kept answers: no compiler is needed
 *    --keep      write the compilers' answers beside the programs
 *    --with HOW  machine only: a compiler and its level, such as "gcc -O2",
 *                in quotes; may be repeated. Without it: gcc and clang at
 *                -O0 -O1 -O2 -O3 -Os
 *    --shrink    cut each wrong program down to the lines that matter
 *    --log FILE  write the progress to FILE as well
 *  Exit 0: nothing WRONG, MISSED or BROKE. 1: something is. 2: usage.
 */
parse source . . me
here = me~left(me~lastPos("/"))
args = .sysCArgs                         /* as the shell gave them: "gcc -O2" is one */
if args~items < 2 then signal usage
which = args[1]~lower; home = qualify(args[2])
if wordpos(which, "c cpp machine") = 0 then signal usage
ending = which; if which == "machine" then ending = "c"
hows = .array~new
files = .array~new; kept = .false; keep = .false; shrink = .false; logFile = ""; random = .nil; i = 3
do while i <= args~items
  select case args[i]
    when "--kept" then kept = .true
    when "--keep" then keep = .true
    when "--shrink" then shrink = .true
    when "--with" then do; i = i + 1; if i > args~items | which \== "machine" then signal usage; hows~append(args[i]); end
    when "--log" then do; i = i + 1; if i > args~items then signal usage; logFile = args[i]; end
    when "--random" then do
      if i + 3 > args~items then signal usage
      random = args~section(i + 1, 3); i = i + 3
      if wordpos(random[1]~upper, "INT TYPED PLAIN") = 0 | \random[2]~datatype("W") | \random[3]~datatype("W") then signal usage
    end
    otherwise do
      if args[i]~left(1) == "-" then signal usage
      if \SysFileExists(args[i]) then do; say "there is no file" args[i]; exit 2; end
      files~append(qualify(args[i]))
    end
  end
  i = i + 1
end
if random == .nil & files~items = 0 then do
  call SysFileTree here"cases/*."ending, "f.", "FO"
  do j = 1 to f.0; files~append(f.j); end
end
files~sort
if which \== "machine" then hows = .array~of("")
else if hows~items = 0 then do cc over .array~of("gcc", "clang"); do o over .array~of("-O0", "-O1", "-O2", "-O3", "-Os"); hows~append(cc o); end; end
adapter = here"adapters/"which".rex"
tmp = SysTempFileName("/tmp/rexxmas-witness-?????"); run = .RwRun~new(tmp)
logging = .RwLogging~new(logFile); log = logging~loggerFor(run, "JUDGE")
results = .array~new
w = run~loaded(adapter, home)
if w[1] == "" then do; say "the interpreter cannot be loaded:" w[2]; exit 2; end
say "tests" w[1]; say "sha256" w[2]
call SysFileTree home"/src/*.cls", "s.", "FO"
if s.0 > 0 & \w[1]~startsWith(home"/src/") then do; say "that is not the one in" home"/src: nothing is tested"; exit 2; end
if random \== .nil then do s = random[2] to random[3]
  kind = random[1]~upper; g = kind; if kind == "PLAIN" then g = "TYPED"
  src = .RwGenerate~new(g, s, kind \== "PLAIN", which == "cpp", which == "machine")~program
  file = tmp"/"kind || s"."ending; .RwRun~write(file, src)
  n = run~native(file)
  do how over hows; results~append(run~judge(log, kind s, n, adapter, home, file, how)); end
end
do file over files
  if kept then do
    n = .RwRun~kept(file".expected")
    if n == .nil then do; log~log(.Log~WARN, "no kept answer:" file); iterate; end
  end
  else n = run~native(file)
  if keep then .RwRun~keep(file".expected", n)
  do how over hows; results~append(run~judge(log, filespec("name", file), n, adapter, home, file, how)); end
end
count. = 0; bad = 0
do r over results
  v = r["verdict"]; count.v = count.v + 1
  if wordpos(v, "WRONG MISSED BROKE READ") = 0 then iterate
  if v \== "READ" then bad = bad + 1
  say v r["name"]; say "  " .RwRun~brief(v, r["native"], r["interpreter"])
  if shrink & \kept & wordpos(v, "WRONG MISSED") > 0 then do
    log~log(.Log~INFO, "cutting down" r["name"])
    do l over run~shrink(adapter, home, .RwRun~read(r["file"]), v, "."ending, r["how"])~makeArray; say "   " l; end
  end
end
line = results~items "programs:"
do v over .array~of("AGREE", "NAMED", "WRONG", "MISSED", "BROKE", "READ", "NOT_THERE", "UNDEFINED", "NO_WITNESS")
  if count.v > 0 then line = line v count.v
end
say line
call SysFileTree tmp"/*", "f.", "FO"
do j = 1 to f.0; call SysFileDelete f.j; end
call SysRmDir tmp
logging~close
exit bad > 0
usage:
  do j = 5 until sourceline(j + 1) == " */"; say sourceline(j)~strip("L", " ")~strip("L", "*"); end
  exit 2
::requires "RwGenerate.cls"
::requires "RwWitness.cls"
