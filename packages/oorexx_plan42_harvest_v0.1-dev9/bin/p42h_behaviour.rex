#!/usr/bin/env rexx
/* p42h_behaviour.rex -- run each Python target's own tests on its source and
 * on its python3 lowering through Plan42, and report every test whose
 * outcome differs (gap G15 of sphere plan42-harvest).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 24 Dec 2026 (0.1-dev6).
 *
 * usage: rexx p42h_behaviour.rex <targets.verified.json> <framework dir>
 *          <work dir> <out dir> [key=value ...]
 *   work dir   the harvest's work dir: checkouts are <work>/src_<id>
 *   only=a,b   these targets only
 *   python=    the interpreter that runs the tests, with pytest and the
 *              targets' test dependencies (default python3)
 *   frontPython= the interpreter that runs py2plan42 and plan42c (python3)
 *   timeout=   seconds for one test run (900)
 *   attribute=0  skip attribution
 *   maxTier=   (2)
 *   support=   what targets' tests need (data/behaviour_support.json)
 */
parse arg verifiedPath frameworkDir workDir outDir rest
signal on syntax name crashed
if verifiedPath = "" | frameworkDir = "" | workDir = "" | outDir = "" then do
  say "usage: rexx p42h_behaviour.rex <targets.verified.json> <framework dir> <work dir> <out dir> [key=value ...]"
  exit 2
end
options = .directory~new
options["framework"] = frameworkDir
options["work"] = workDir
options["out"] = outDir
options["only"] = ""
options["python"] = "python3"
options["frontPython"] = "python3"
options["timeout"] = 900
options["attribute"] = .true
options["maxAttributeIds"] = 200
options["maxTier"] = 2
parse source . . self
options["support"] = filespec("location", self) || "../data/behaviour_support.json"
do w over rest~makeArray(" ")
  if w = "" then iterate
  parse var w key "=" value
  select
    when key = "only" then options["only"] = value~changeStr(",", " ")
    when key = "attribute" then options["attribute"] = (value \= "0")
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
logging = .P42hLogging~new("plan42-harvest-behaviour", outDir || "/behaviour.log")
say "p42h_behaviour" .P42hBehaviour~module_version "framework:" frameworkName
verified = .P42hJson~parseFile(verifiedPath)
report = .P42hBehaviour~new(verified, logging, options)~run
report["schema"] = "plan42.harvest.behaviour/1"
report["tool"] = "p42h_behaviour.rex" .P42hBehaviour~module_version
report["framework"] = frameworkName
report["python"] = .P42hShell~run(options["python"] "--version")["out"]~makeString("L", " ")
report["finished_at"] = date("S") || "T" || time("N")
report["credits"] = "Architecture: Tom Dyer. Code: Claude (Opus 5.5)."
.P42hShell~writeText(outDir || "/behaviour.json", .P42hJson~encode(report) || "0a"x)
total = 0
differ = 0
do t over report["targets"]
  if t["status"] \== "checked" then iterate
  total = total + t["passed_orig"]
  differ = differ + t["broken_count"]
end
say "p42h_behaviour done:" report["targets"]~items "targets; tests passing on the source:" total || "; differing on the lowering:" differ
logging~close
exit 0

crashed:
  c = condition("O")
  say "p42h_behaviour SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  if c \== .nil then say "  " c["MESSAGE"] "at" c["POSITION"] "in" c["PROGRAM"]
  exit 1

::requires "P42hBehaviour.cls"
::requires "P42hSupport.cls"
