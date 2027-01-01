#!/usr/bin/env rexx
/* plan42_conformance.rex -- run every conformance case through every
 * generation route, execute the generated program and compare its output
 * with the expected output.  A route passes a case only on identical lines.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 18 Dec 2026.
 *
 * Usage (from the package root):
 *   rexx tests/plan42_conformance.rex [report.json] [route,route,...]
 * Routes: rp-python3 rp-oorexx pc-python3 pc-oorexx pc-classicrexx pc-bash pc-c
 * Exit 0 only if every route named in mustPass passes every case and no
 * route named in neverWrong prints a wrong answer (it may refuse).
 * dev10: a result is PASS (identical lines), REFUSED (non-zero rc with an
 * "unresolved" message: the generator declined loudly), WRONG (different
 * output), RUN_FAIL (crash) or GEN_FAIL (no program).
 */
parse arg reportPath only
signal on syntax name crashed
if reportPath = "" then reportPath = "reports/conformance.json"
/* routes that must pass for the suite to pass; the rest are measured */
mustPass = "rp-python3 rp-oorexx pc-python3 pc-oorexx pc-classicrexx"
/* dev10: routes that may refuse but must never print a wrong answer */
neverWrong = "pc-bash pc-c"

routes = .array~new
/* rp-* routes run through the runner itself (its --arg contract) */
routes~append(route("rp-python3", "true", "rexx run_plan42.rex {spec} --target PYTHON3 --quiet {runargs}"))
routes~append(route("rp-oorexx", "true", "rexx run_plan42.rex {spec} --target OOREXX --quiet {runargs}"))
routes~append(route("pc-python3", "python3 tools/plan42c.py {spec} --target python3 -o {out}.py", "python3 {out}.py {flags}"))
routes~append(route("pc-oorexx", "python3 tools/plan42c.py {spec} --target oorexx -o {out}.rex", "rexx {out}.rex {positional}"))
routes~append(route("pc-classicrexx", "python3 tools/plan42c.py {spec} --target classicrexx -o {out}.rex", "rexx {out}.rex {positional}"))
routes~append(route("pc-bash", "python3 tools/plan42c.py {spec} --target bash -o {out}.sh", "bash {out}.sh {positional}"))
routes~append(route("pc-c", "python3 tools/plan42c.py {spec} --target c -o {out}.c", "cc -std=c11 -w -o {out}.bin {out}.c && {out}.bin {positional}"))

cases = .json~fromJsonFile("tests/conformance/cases.json")["cases"]
work = "_plan42_tmp/conformance"
call run "mkdir -p" work
results = .array~new
fails = 0
do r over routes
  if only \= "" then do
    if wordpos(r["id"], only~changeStr(",", " ")) = 0 then iterate
  end
  pass = 0
  refused = 0
  do c over cases
    res = runCase(r, c, work)
    results~append(res)
    say left(res["status"], 10) left(r["id"], 15) c["id"] res["detail"]
    if res["status"] = "PASS" then pass = pass + 1
    else do
      if res["status"] = "REFUSED" then refused = refused + 1
      if wordpos(r["id"], mustPass) > 0 then fails = fails + 1
      else if res["status"] = "WRONG" & wordpos(r["id"], neverWrong) > 0 then fails = fails + 1
    end
  end
  /* PASS, then REFUSED (loud, no output: allowed on a measured route), then
     the rest (WRONG output, crash, generator failure) */
  say "ROUTE" r["id"] pass || "/" || cases~items "refused" refused "other" cases~items - pass - refused
end

/* dev14: the in-process generator is retired (Tom Dyer, 19 Dec 2026); its
   route must refuse, with rc 2 and no program */
xr = run("rexx run_plan42.rex examples/hello_math.plan42.json --target PYTHON3 --generator rexx --dry-run --quiet")
said = ""
do line over xr["out"]
  said = said line
end
retiredOk = (xr["rc"] = 2) & (said~pos("retired") > 0)
if retiredOk then verdict = "REFUSED"
else verdict = "FAIL"
say left(verdict, 10) "rp-legacy       the retired --generator rexx route refuses"
if \retiredOk then fails = fails + 1

report = .directory~new
report["schema"] = "plan42.conformance.report/1"
report["when"] = date("S") || "T" || time("N")
parse version ver
report["interpreter"] = ver
report["required_routes"] = mustPass
report["never_wrong_routes"] = neverWrong
report["retired_route_refuses"] = retiredOk
report["results"] = results
s = .stream~new(reportPath)
s~open("WRITE REPLACE")
s~charout(.json~toJSON(report, .true))
s~close
if fails = 0 then do
  say "PASS plan42 conformance: required routes" mustPass || "; never wrong:" neverWrong
  exit 0
end
say "FAIL plan42 conformance:" fails "required result(s) failed"
exit 1

route: procedure
  use arg id, gen, exec
  d = .directory~new
  d["id"] = id
  d["gen"] = gen
  d["exec"] = exec
  return d

runCase: procedure
  use arg r, c, work
  out = work || "/" || r["id"] || "_" || c["id"]
  flags = ""
  positional = ""
  runargs = ""
  do pair over c["args"]
    flags = flags "--" || pair[1] q(pair[2])
    positional = positional q(pair[2])
    runargs = runargs "--arg" q(pair[1] || "=" || pair[2])
  end
  res = .directory~new
  res["route"] = r["id"]
  res["case"] = c["id"]
  g = r["gen"]~changeStr("{spec}", c["spec"])~changeStr("{out}", out)
  gr = run(g)
  if gr["rc"] \= 0 then do
    res["status"] = "GEN_FAIL"
    res["detail"] = "rc=" || gr["rc"] lastLine(gr)
    return res
  end
  x = r["exec"]~changeStr("{spec}", c["spec"])~changeStr("{out}", out)~changeStr("{flags}", strip(flags))~changeStr("{positional}", strip(positional))~changeStr("{runargs}", strip(runargs))
  xr = run(x)
  got = .array~new
  do line over xr["out"]
    if line~left(8) == "[plan42]" then iterate
    got~append(line)
  end
  res["output"] = got
  /* a route named in refused_by must refuse loudly: non-zero rc and an
     unresolved message, never output */
  refusers = c["refused_by"]
  if refusers \== .nil then do
    if refusers~hasItem(r["id"]) then do
      said = ""
      do line over xr["out"]
        said = said line
      end
      do line over xr["err"]
        said = said line
      end
      if xr["rc"] \= 0 then do
        if said~pos("unresolved") > 0 then do
          res["status"] = "PASS"
          res["detail"] = "(refused as required)"
          return res
        end
      end
      res["status"] = "WRONG"
      res["detail"] = "route must refuse loudly; rc=" || xr["rc"]
      return res
    end
  end
  /* dev10: a loud refusal (non-zero rc and an unresolved message, no
     wrong output) is told apart from a crash or a wrong answer */
  if xr["rc"] \= 0 then do
    said = ""
    do line over xr["out"]
      said = said line
    end
    do line over xr["err"]
      said = said line
    end
    if said~pos("unresolved") > 0 then do
      res["status"] = "REFUSED"
      res["detail"] = lastLine(xr)
      return res
    end
  end
  if xr["rc"] \= 0 then do
    res["status"] = "RUN_FAIL"
    res["detail"] = "rc=" || xr["rc"] lastLine(xr)
    return res
  end
  want = c["expected"]
  if got~items = want~items then do
    same = .true
    do i = 1 to want~items
      if got[i] \== want[i] then same = .false
    end
    if same then do
      res["status"] = "PASS"
      res["detail"] = ""
      return res
    end
  end
  res["status"] = "WRONG"
  res["detail"] = "got" got~items "lines, wanted" want~items || ";" firstDiff(got, want)
  return res

firstDiff: procedure
  use arg got, want
  n = max(got~items, want~items)
  do i = 1 to n
    g = ""
    w = ""
    if i <= got~items then g = got[i]
    if i <= want~items then w = want[i]
    if g \== w then return "line" i "got [" || g~left(40) || "] wanted [" || w || "]"
  end
  return ""

lastLine: procedure
  use arg r
  if r["err"]~items > 0 then return r["err"][r["err"]~items]~left(120)
  if r["out"]~items > 0 then return r["out"][r["out"]~items]~left(120)
  return ""

q: procedure
  use arg s
  return "'" || s~changeStr("'", "'\''") || "'"

run: procedure
  use arg cmd
  o = .array~new
  e = .array~new
  address system cmd with output using (o) error using (e)
  d = .directory~new
  d["rc"] = rc
  d["out"] = o
  d["err"] = e
  return d

crashed:
  say "plan42_conformance SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  exit 1

::requires "json.cls"
