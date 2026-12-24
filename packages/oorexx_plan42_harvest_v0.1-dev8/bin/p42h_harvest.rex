#!/usr/bin/env rexx
/* p42h_harvest.rex -- harvest Plan42 patterns from the pinned target list
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * Usage:
 *   rexx p42h_harvest.rex <targets.verified.json> <framework dir> <work dir> <out dir> [options]
 * Options (key=value):
 *   languages=python3        front-end languages to harvest (comma list)
 *   normalise=python3        Plan42 generator targets for normalised records
 *   probe=python3,oorexx,bash  backends tried once, result in report.json
 *   only=id,id               restrict to these target ids
 *   maxTier=2                skip targets above this tier
 *   minProjects=2  minSupport=3  minSize=8  maxSize=400  lggHoles=2  maxSamples=5
 *   maxEmit=0                emit only the N most-supported patterns (0 = all)
 */
parse arg verifiedPath frameworkDir workDir outDir rest
signal on syntax name crashed
if verifiedPath = "" | frameworkDir = "" | workDir = "" | outDir = "" then do
  say "usage: rexx p42h_harvest.rex <targets.verified.json> <framework dir> <work dir> <out dir> [key=value ...]"
  exit 2
end
options = .directory~new
options["framework"] = frameworkDir
options["work"] = workDir
options["out"] = outDir
options["languages"] = .array~of("python3")
options["normaliseTo"] = .array~of("PYTHON3")
options["probe"] = .array~of("PYTHON3", "OOREXX", "BASH")
options["only"] = ""
options["maxTier"] = 2
options["minProjects"] = 2
options["minSupport"] = 3
options["minSize"] = 8
options["maxSize"] = 400
options["lggHoles"] = 2
options["maxSamples"] = 5
options["maxEmit"] = 0
options["frontPython"] = "python3"         /* dev7: the interpreter that runs the Python front end */
do w over rest~makeArray(" ")
  if w = "" then iterate
  parse var w key "=" value
  select
    when key = "languages" then options["languages"] = value~makeArray(",")
    when key = "normalise" then options["normaliseTo"] = value~upper~makeArray(",")
    when key = "probe" then options["probe"] = value~upper~makeArray(",")
    when key = "only" then options["only"] = value~changeStr(",", " ")
    otherwise options[key] = value
  end
end
.P42hShell~run("mkdir -p" .P42hShell~q(workDir) .P42hShell~q(outDir))
/* dev4: the Plan42 release, written on every record; and what each C
   target needs so that the parser can read it (cSupport=none turns it off,
   cSupport=<file> names another file) */
options["frameworkName"] = filespec("name", frameworkDir~strip("T", "/"))
if SysFileExists(frameworkDir || "/integration.json") then do
  fw = .P42hJson~parseFile(frameworkDir || "/integration.json")
  fwPackage = fw["package"]
  if fwPackage \== .nil then options["frameworkName"] = fwPackage["name"] fwPackage["version"]
end
parse source . . self
supportPath = filespec("location", self) || "../data/c_support.json"
if options~hasIndex("cSupport") then supportPath = options["cSupport"]
if supportPath = "none" then supportPath = ""
options["cSupport"] = .P42hCSupport~new(supportPath)
logging = .P42hLogging~new("plan42-harvest", outDir || "/harvest.log")
hasher = .P42hHasher~new
say "p42h_harvest" .P42hHarvest~module_version "hasher:" hasher~providerNote
verified = .P42hJson~parseFile(verifiedPath)
harvest = .P42hHarvest~new(verified, logging, hasher, options)
report = harvest~run
report["schema"] = "plan42.harvest.report/1"
report["tool"] = "p42h_harvest.rex" .P42hHarvest~module_version
report["hasher"] = hasher~providerNote
report["targets_file"] = verifiedPath
/* dev3: the Plan42 release that made the tables.  A table from an older
   front end can hold lifts that a later release found to be wrong. */
report["framework"] = options["frameworkName"]
/* dev7: the interpreter whose grammar read the Python targets */
report["front_python"] = .P42hShell~run(options["frontPython"] "--version")["out"]~makeString("L", " ")~strip
report["c_support"] = options["cSupport"]~source
report["json_lone_surrogates_replaced"] = .P42hJson~replacedSurrogates
report["finished_at"] = date("S") || "T" || time("N")
report["credits"] = verified["credits"]
.P42hShell~writeText(outDir || "/report.json", .P42hJson~encode(report) || "0a"x)
say "p42h_harvest done: patterns" report["patterns"] "(cross-project" report["patterns_cross_project"] || ", single-project" report["patterns_single_project"] || ") edges" report["edges"] "files" report["frontend_ok"] "parsed," report["frontend_failed"] "front-end failures"
logging~close
exit 0

crashed:
  c = condition("O")
  say "p42h_harvest SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  if c \== .nil then say "  " c["MESSAGE"] "at" c["POSITION"] "in" c["PROGRAM"]
  exit 1

::requires "P42hHarvest.cls"
::requires "P42hCSupport.cls"
::requires "P42hSupport.cls"
