#!/usr/bin/env rexx
/* unit.rex - one attempt at one unit, in its own process, started by an MI.
 *
 * The MI gives it a unit folder holding unit.json. This process loads the
 * application named there, runs the unit through EstateUnitContext, and
 * writes result.json. Outputs are published to the material store only when
 * the application answers OK; anything else leaves them staged and they are
 * deleted with the folder. A crash leaves no result.json: the MI reads the
 * exit status instead (137 is SIGKILL, as from the kernel's OOM killer).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
parse arg root unitDir .
if root == "" | unitDir == "" then do
  say "unit.rex is started by an Estate Jobs MI"
  exit 2
end
config = .EstateConfig~new(root)
signal on syntax name crashed
spec = .EstateFiles~plain(.EstateFiles~readJson(unitDir || "/unit.json"))
unit = .EstateUnit~fromTable(spec["unit"])
attempt = spec["attempt"]
/* OpenSSL before any digest: inputs are checked and outputs named by it */
ignore = .EstateCrypto~install(config)
store = .EstateMaterialStore~new(config)
app = .EstateApps~new(config)~app(unit~appId)
ctx = .EstateUnitContext~new(unit, attempt, store, unitDir, spec["readQuota"], spec["writeQuota"])
ignore = ctx~observe("started", 0)
outcome = app~run(unit, ctx)
if outcome == .nil then outcome = .EstateUnitResult~failed("CODE", "run answered nothing")
do r over ctx~readers
  r~close
end
if outcome~isOk then do
  zone = .EstateApps~outputZone(unit)
  refs = .array~new
  do s over ctx~sinks
    s~close
    refs~append(store~adoptStaged(s~path, unit~unitId || "." || s~name, "application/octet-stream", zone))
  end
  outcome = outcome~withOutputs(refs)
end
call finish outcome
exit 0

crashed:
  co = condition("O")
  message = co["MESSAGE"]
  if co~hasIndex("ADDITIONAL") then do a over co["ADDITIONAL"]
    message = message a
  end
  select
    when message~pos("CANCELLED") > 0 then res = .EstateUnitResult~failed("ENVIRONMENT", "cancelled:" message)
    /* this machine cannot digest at speed: another MI may */
    when message~pos("crypto provider not answering") > 0 | message~pos("did not stream through foreign.openssl.crypto") > 0 then res = .EstateUnitResult~failed("ENVIRONMENT", message)
    /* error 5: the interpreter could not get memory */
    when co["CODE"]~left(2) == "5." then res = .EstateUnitResult~failed("ENVIRONMENT", "MEMORY:" message)
    when message~pos("INPUT") > 0 then res = .EstateUnitResult~failed("INPUT", message)
    otherwise res = .EstateUnitResult~failed("CODE", message "(line" co["POSITION"] || ")")
  end
  signal on syntax name lost
  call finish res
  exit 0
lost:
  exit 3

finish: procedure expose unitDir attempt
  use arg res
  t = res~toTable
  t["attempt"] = attempt
  .EstateFiles~writeJson(unitDir || "/result.json", t)
  return

::requires "EstateApps.cls"
