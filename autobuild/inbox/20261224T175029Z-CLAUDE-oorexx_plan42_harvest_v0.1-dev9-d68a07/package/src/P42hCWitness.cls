/* P42hCWitness.cls -- does Plan42's C route compute what C computes?
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
 * 24 Dec 2026 (oorexx_plan42_harvest 0.1-dev8).  The corpus and its
 * manifest are ChatGPT's (Rexxmas C interpreter v0.5, c-side-v05/shared):
 * C programs whose main returns a defined value (RETURN), and programs
 * whose behaviour C leaves undefined or a policy refuses (REFUSE).
 *
 * For each case:
 *   1. a witness source: the case with main renamed witness (by the macro
 *      main, as the interpreter's native_oracle.sh does), and a main that
 *      prints witness()'s full value;
 *   2. RETURN: the host C compiler builds and runs it -- the native result,
 *      checked against the manifest;
 *   3. c2plan42 lifts it; plan42c lowers it to each target; each runs;
 *   4. each target's outcome:
 *        same                  prints what the native program prints
 *        refused               a loud refusal (when lowered, or when run)
 *        stopped with an error an error that is not a refusal (a fault)
 *        WRONG                 printed something else, silently (a fault)
 *        C does not compile    the C target wrote C its compiler rejects (a fault)
 *        timeout
 *      a REFUSE case has no right answer; its outcome is refused, stopped
 *      with an error, value (printed one) or nothing printed.
 *   5. with cinterp=, the interpreter's own witness.rex is run on the case
 *      too, as a third opinion (RETURN value or REFUSE category).
 * Nothing leaves the machine.
 */
::class P42hCWitness public

::method module_version class
  return "0.1-dev8"
::method module_lastChanged class
  return "2026-12-24"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose logging options
  use strict arg logging, options
  logging~watch("P42hCWitness", "RUN")
  logging~watch("P42hCWitness", "CASE")

::method run public
  expose logging options
  log = logging~for(self, "RUN")
  report = .directory~new
  report["cases"] = .array~new
  rows = self~manifest(options["corpus"] || "/manifest.tsv")
  log~log(.Log~INFO, "C witness:" rows~items "cases; targets" options["targets"]~makeString("L", " ") || "; framework" options["framework"])
  include = .P42hShell~run(options["cc"] "-print-file-name=include")["out"]~makeString("L", "")~strip
  options["ccInclude"] = include
  todo = .array~new
  do row over rows
    if options["only"] \== "" & wordpos(row["file"], options["only"]) = 0 then iterate
    if options["mode"] \== "" & row["mode"] \== options["mode"] then iterate
    todo~append(row)
  end
  n = 0
  do row over todo
    n = n + 1
    report["cases"]~append(self~case(row, n, todo~items))
  end
  report["totals"] = self~totals(report["cases"])
  return report

/* manifest.tsv: file TAB RETURN|REFUSE TAB value or category */
::method manifest public
  use strict arg path
  out = .array~new
  lines = .P42hShell~readLines(path)
  if lines == .nil then return out
  do line over lines
    if line~strip == "" then iterate
    parse var line file "09"x mode "09"x expected "09"x .
    row = .directory~new
    row["file"] = file~strip
    row["mode"] = mode~strip
    row["expected"] = expected~strip
    out~append(row)
  end
  return out

/* the case as a witness program: main renamed by the macro, and a main
   that prints witness()'s full value */
::method witnessSource public
  use strict arg text
  nl = "0a"x
  return "#include <stdio.h>" || nl || "#define main witness" || nl || text || nl || -
    "#undef main" || nl || 'int main(void) { printf("%d\n", witness()); return 0; }' || nl

::method case private
  expose logging options
  use strict arg row, n, total
  log = logging~for(self, "CASE")
  file = row["file"]
  r = .directory~new
  r["file"] = file
  r["mode"] = row["mode"]
  r["expected"] = row["expected"]
  r["targets"] = .directory~new
  dir = options["out"] || "/cases/" || file~changeStr(".c", "")
  .P42hShell~run("rm -rf" .P42hShell~q(dir) "&& mkdir -p" .P42hShell~q(dir))
  text = .P42hShell~readText(options["corpus"] || "/" || file)
  if text == .nil then do
    r["status"] = "no source"
    log~log(.Log~WARN, "[" || n || "/" || total || "]" file "- no source")
    return r
  end
  src = dir || "/case.c"
  .P42hShell~writeText(src, self~witnessSource(text))
  native = .nil
  if row["mode"] == "RETURN" then do
    b = .P42hShell~run(options["cc"] "-std=c17 -w -o" .P42hShell~q(dir || "/native") .P42hShell~q(src))
    if b["rc"] \= 0 then do
      r["status"] = "native does not compile"
      log~log(.Log~WARN, "[" || n || "/" || total || "]" file "- the host compiler rejects it")
      return r
    end
    nat = .P42hShell~run("timeout" options["timeout"] .P42hShell~q(dir || "/native"))
    native = nat["out"]~makeString("L", "0a"x)
    last = ""
    if nat["out"]~items > 0 then last = nat["out"][nat["out"]~items]~strip
    r["native"] = last
    r["native_agrees"] = (last == row["expected"])
  end
  if options["cinterp"] \== "" then do
    w = .P42hShell~run("cd" .P42hShell~q(options["corpus"]) "&& timeout" options["timeout"] "rexx" .P42hShell~q(options["cinterp"]) .P42hShell~q(file))
    parse value w["out"]~makeString("L", " ") with verdict "09"x what "09"x .
    r["interpreter"] = verdict what
  end
  lift = .P42hShell~run(options["python"] "-I" .P42hShell~q(options["framework"] || "/tools/c2plan42.py") .P42hShell~q(src) -
    "-I" .P42hShell~q(options["ccInclude"]) "-o" .P42hShell~q(dir || "/spec.json"))
  if lift["rc"] \= 0 then do
    r["status"] = "lift failed"
    r["why"] = lift["err"]~makeString("L", " ")~right(200)~strip
    log~log(.Log~INFO, "[" || n || "/" || total || "]" file row["mode"] row["expected"] "- lift failed")
    return r
  end
  r["status"] = "lifted"
  line = ""
  do t over options["targets"]
    outcome = self~target(t, dir, row["mode"], native)
    r["targets"][t] = outcome
    line = line t outcome || ";"
  end
  log~log(.Log~INFO, "[" || n || "/" || total || "]" file row["mode"] row["expected"] "-" line~strip("T", ";")~strip)
  return r

::method target private
  expose options
  use strict arg t, dir, mode, native
  ext = ".rex"
  if t == "python3" then ext = ".py"
  if t == "c" then ext = ".c"
  low = dir || "/low_" || t || ext
  c = .P42hShell~run(options["python"] .P42hShell~q(options["framework"] || "/tools/plan42c.py") .P42hShell~q(dir || "/spec.json") -
    "--target" t "-o" .P42hShell~q(low))
  if c["rc"] \= 0 | \SysFileExists(low) then return "refused"
  select
    when t == "python3" then cmd = options["python"] .P42hShell~q(low)
    when t == "c" then do
      b = .P42hShell~run(options["cc"] "-std=c17 -w -o" .P42hShell~q(dir || "/low_c") .P42hShell~q(low) "-lm")
      if b["rc"] \= 0 then return "C does not compile"
      cmd = .P42hShell~q(dir || "/low_c")
    end
    otherwise cmd = "rexx" .P42hShell~q(low)
  end
  run = .P42hShell~run("timeout" options["timeout"] cmd)
  return self~classify(mode, run["rc"], run["out"]~makeString("L", "0a"x), run["err"]~makeString("L", "0a"x), native)

/* one run's outcome; native is .nil for a REFUSE case */
::method classify public
  use strict arg mode, rc, out, err, native
  all = (out || "0a"x || err)~lower
  if rc = 124 then return "timeout"
  if all~pos("unresolved") > 0 | all~pos("not supported") > 0 | all~pos("pointer arithmetic needs a pointer into a list") > 0 then
    return "refused"
  if mode == "RETURN" & native \== .nil then do
    if out == native then return "same"
  end
  if rc \= 0 | all~pos("traceback") > 0 | all~pos("runtime error") > 0 | all~pos("plan42 raised") > 0 then
    return "stopped with an error"
  if mode == "RETURN" then return "WRONG"
  if out~strip == "" then return "nothing printed"
  return "value"

::method totals private
  use strict arg cases
  t = .directory~new
  faults = .array~new
  do c over cases
    key = c["mode"]
    if \t~hasIndex(key) then t[key] = .directory~new
    if c["status"] \== "lifted" then do
      by = t[key]
      by[c["status"]] = self~bump(by[c["status"]])
      if c["mode"] == "RETURN" then faults~append(c["file"] "-" c["status"])
      iterate
    end
    do tg over c["targets"]~allIndexes
      if \t[key]~hasIndex(tg) then t[key][tg] = .directory~new
      o = c["targets"][tg]
      t[key][tg][o] = self~bump(t[key][tg][o])
      if c["mode"] == "RETURN" & wordpos(o, "same refused") = 0 then faults~append(c["file"] tg "-" o)
    end
  end
  t["faults"] = faults
  return t

::method bump private
  use strict arg v
  if v == .nil then return 1
  return v + 1

::requires "P42hSupport.cls"
