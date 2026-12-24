#!/usr/bin/env rexx
/* p42h_cwitness.rex -- run a C corpus with known results through Plan42's
 * C route and report, per target, what agrees with C, what is refused, and
 * what is wrong.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 24 Dec 2026 (0.1-dev8).
 * Corpus format: ChatGPT's Rexxmas C interpreter (manifest.tsv beside the
 * .c files: file TAB RETURN|REFUSE TAB value or category).
 *
 * usage: rexx p42h_cwitness.rex <corpus dir> <framework dir> <out dir> [key=value ...]
 *   targets=python3,oorexx,classic_rexx,c   the Plan42 targets (this default)
 *   mode=RETURN|REFUSE   one kind of case only (default both)
 *   only=a.c,b.c         these cases only
 *   cc=gcc               the host C compiler (the native witness)
 *   python=python3       the interpreter that runs c2plan42, plan42c and the
 *                        python3 lowering
 *   timeout=30           seconds for one run
 *   cinterp=             the interpreter's witness.rex, as a third opinion
 * Writes cwitness.json and cwitness.log in <out dir>; exit 0 when no RETURN
 * case has a fault, 1 when one has, 2 on a usage error.
 */
parse arg corpusDir frameworkDir outDir rest
signal on syntax name crashed
if corpusDir = "" | frameworkDir = "" | outDir = "" then do
  say "usage: rexx p42h_cwitness.rex <corpus dir> <framework dir> <out dir> [key=value ...]"
  exit 2
end
options = .directory~new
options["corpus"] = corpusDir
options["framework"] = frameworkDir
options["out"] = outDir
options["targets"] = .array~of("python3", "oorexx", "classic_rexx", "c")
options["mode"] = ""
options["only"] = ""
options["cc"] = "gcc"
options["python"] = "python3"
options["timeout"] = 30
options["cinterp"] = ""
do w over rest~makeArray(" ")
  if w = "" then iterate
  parse var w key "=" value
  select
    when key = "targets" then options["targets"] = value~makeArray(",")
    when key = "only" then options["only"] = value~changeStr(",", " ")
    when key = "mode" then options["mode"] = value~upper
    otherwise options[key] = value
  end
end
.P42hShell~run("mkdir -p" .P42hShell~q(outDir))
frameworkName = filespec("name", frameworkDir~strip("T", "/"))
if SysFileExists(frameworkDir || "/integration.json") then do
  fw = .P42hJson~parseFile(frameworkDir || "/integration.json")
  fwPackage = fw["package"]
  if fwPackage \== .nil then frameworkName = fwPackage["name"] fwPackage["version"]
end
logging = .P42hLogging~new("plan42-harvest-cwitness", outDir || "/cwitness.log")
say "p42h_cwitness" .P42hCWitness~module_version "framework:" frameworkName
report = .P42hCWitness~new(logging, options)~run
report["schema"] = "plan42.harvest.cwitness/1"
report["tool"] = "p42h_cwitness.rex" .P42hCWitness~module_version
report["framework"] = frameworkName
report["corpus"] = corpusDir
report["cc"] = .P42hShell~run(options["cc"] "--version")["out"][1]
report["finished_at"] = date("S") || "T" || time("N")
report["credits"] = "Architecture: Tom Dyer. Code: Claude (Opus 5.5). Corpus and manifest format: ChatGPT (Rexxmas C interpreter v0.5)."
.P42hShell~writeText(outDir || "/cwitness.json", .P42hJson~encode(report) || "0a"x)
faults = report["totals"]["faults"]
do mode over .array~of("RETURN", "REFUSE")
  if \report["totals"]~hasIndex(mode) then iterate
  by = report["totals"][mode]
  do t over options["targets"]
    if \by~hasIndex(t) then iterate
    line = ""
    do o over by[t]~allIndexes~sort
      line = line o by[t][o] || ","
    end
    say "p42h_cwitness" mode t || ":" line~strip("T", ",")~strip
  end
end
say "p42h_cwitness done:" report["cases"]~items "cases; faults in defined cases:" faults~items
do f over faults
  say "  fault:" f
end
logging~close
if faults~items > 0 then exit 1
exit 0

crashed:
  c = condition("O")
  say "p42h_cwitness SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  if c \== .nil then say "  " c["MESSAGE"] "at" c["POSITION"] "in" c["PROGRAM"]
  exit 2

::requires "P42hCWitness.cls"
::requires "P42hSupport.cls"
