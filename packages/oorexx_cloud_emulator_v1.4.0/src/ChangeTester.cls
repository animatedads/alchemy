/* ChangeTester.cls - test a firewall change script before it
   touches anything real. Architecture: Tom Dyer. Code: Muse,
   28 Dec 2026. "Just imagine if you could test if your script to
   change the firewall actually worked."

   Snapshot before, run the customer script (aws/az/gcloud/oci/
   ibmcloud-shaped lines, generic DSL, or rexx: lines) against the
   emulated cloud, then probe flows with evaluate() and compare
   with named assertions. Catches: script said OK but nothing
   changed, wrong account/region, eventual-consistency stale
   reads, partial failure mid-script, non-idempotent second run.
   Generates a rollback plan from the journal delta and can apply
   it and verify the digest returns to the snapshot.

   Nothing here is a real cloud: in-process model, token payloads. */

::class ChangeTester public
::method init
  expose cloud assertions results reportLines beforeDigest -
    afterDigest journalBefore scriptLines rollbackPlan
  use arg cloud
  assertions = .array~new
  results = .array~new
  reportLines = .array~new
  rollbackPlan = .array~new
  beforeDigest = ""; afterDigest = ""; journalBefore = 0
  scriptLines = .array~new

::method modelDigest
  /* state digest without the tick: advancing time for eventual
     consistency must not look like a configuration change */
  expose cloud
  f = cloud~freeze
  lines = f~makearray("0A"x)
  keep = .array~new
  do l over lines
    if l~left(6) = "cloud " then iterate
    if l~left(7) = "digest " then leave
    keep~append(l)
  end
  return cloud~digestOf(keep~makestring("L", "0A"x))

::method expect
  /* expect(name, srcIp, dstIp, proto, port, ALLOW|DROP)
     The flow verdict required AFTER the script runs. A guard is
     just an expect of the verdict that must not change. */
  expose assertions
  use arg name, src, dst, proto, port, want
  a = .directory~new
  a["kind"] = "flow"; a["name"] = name; a["src"] = src
  a["dst"] = dst; a["proto"] = proto; a["port"] = port
  a["want"] = want~upper
  assertions~append(a)
  return "expect" name want src "->" dst proto port

::method expectAudit
  /* expectAudit(name, needle, present|absent) - e.g. the audit
     must NOT contain ssh-open-to-world after the change. */
  expose assertions
  use arg name, needle, want
  a = .directory~new
  a["kind"] = "audit"; a["name"] = name; a["needle"] = needle
  a["want"] = want~lower
  assertions~append(a)
  return "expect-audit" name needle want

::method verdictOf
  expose cloud
  use arg a
  v = cloud~evaluate(a["src"], a["dst"], a["proto"], a["port"])
  return v~word(1) v

::method record
  expose results reportLines
  use arg ok, name, detail
  tag = "FAIL"; if ok then tag = "PASS"
  line = tag name "-" detail
  results~append(line)
  reportLines~append(line)
  return line

::method run
  /* run(scriptLines, opts)
     opts directory, all optional:
       account, region  - where the script THINKS it is running
       actor            - journal attribution for the script
       eventualTicks    - simulate stale reads for N ticks
       stopOnError      - 1 (default): halt at first refused line
       checkIdempotent  - 1: run the script a second time
     Returns the report text; ~passed says the overall verdict. */
  expose cloud assertions results reportLines beforeDigest -
    afterDigest journalBefore scriptLines rollbackPlan
  use arg lines, opts
  if \arg(2, "E") | opts = .nil | opts = "" then opts = .directory~new
  scriptLines = lines
  results = .array~new; reportLines = .array~new
  rollbackPlan = .array~new

  /* snapshot */
  beforeDigest = self~modelDigest
  journalBefore = cloud~journal~items
  before = .directory~new
  do a over assertions
    if a["kind"] = "flow" then before[a["name"]] = self~verdictOf(a)
  end
  reportLines~append("snapshot digest" beforeDigest -
    "account" cloud~account "region" cloud~region -
    "provider" cloud~provider)
  do a over assertions
    if a["kind"] = "flow" then -
      reportLines~append("  before" a["name"]":" before[a["name"]])
  end

  /* wrong account / region: the script runs somewhere else, so
     here nothing changes - and the tester says so by name. */
  wrongPlace = ""
  if opts["account"] \= .nil, opts["account"] \= "", -
     opts["account"] \= cloud~account then -
    wrongPlace = "wrong-account script targets" opts["account"] -
      "cloud is" cloud~account
  if opts["region"] \= .nil, opts["region"] \= "", -
     opts["region"] \= cloud~region then -
    wrongPlace = wrongPlace "wrong-region script targets" -
      opts["region"] "cloud is" cloud~region
  /* also sniff --region/--profile inside the script itself */
  do l over lines
    if l~pos("--region") > 0 then do
      parse var l . "--region" r .
      r = r~strip~strip("both", "=")
      if r \= "", r \= cloud~region then -
        wrongPlace = wrongPlace "wrong-region script line names" r -
          "cloud is" cloud~region
    end
  end
  if wrongPlace \= "" then do
    x = self~record(.false, "target", wrongPlace~strip -
      "- script not applied here, nothing changed")
    return self~finish(before)
  end
  x = self~record(.true, "target", -
    "account" cloud~account "region" cloud~region)

  if opts["actor"] \= .nil, opts["actor"] \= "" then -
    x = cloud~setActor(opts["actor"])

  /* apply */
  stopOnError = 1
  if opts["stopOnError"] \= .nil then stopOnError = opts["stopOnError"]
  applied = self~applyLines(lines, stopOnError, "run")
  afterDigest = self~modelDigest
  reportLines~append("after digest" afterDigest)

  /* script said OK but nothing changed */
  if applied["okLines"] > 0, afterDigest = beforeDigest then -
    x = self~record(.false, "effect", -
      "ok-but-no-change:" applied["okLines"] -
      "line(s) said OK, state digest unchanged" beforeDigest)
  else if afterDigest \= beforeDigest then -
    x = self~record(.true, "effect", -
      "state changed" beforeDigest "->" afterDigest)
  else -
    x = self~record(.true, "effect", -
      "no change, and no line claimed one")

  /* partial failure */
  if applied["failedLine"] > 0 then do
    detail = "partial-failure at line" applied["failedLine"]":" -
      applied["failedText"]
    if applied["skipped"] > 0 then -
      detail = detail "-" applied["skipped"] "line(s) never ran;" -
        "earlier lines are already applied (half a change)"
    x = self~record(.false, "script", detail)
  end
  else x = self~record(.true, "script", -
    applied["okLines"] "line(s) applied, none refused")

  /* eventual consistency: first read is stale, then it converges */
  eventual = 0
  if opts["eventualTicks"] \= .nil then eventual = opts["eventualTicks"]
  if eventual > 0 then do
    stale = 0
    do a over assertions
      if a["kind"] = "flow" then do
        now = self~verdictOf(a)
        if now~word(1) \= before[a["name"]]~word(1) then stale = stale + 1
      end
    end
    x = cloud~advanceTick(eventual)
    x = self~record(.true, "eventual-consistency", -
      "reads stale for" eventual "tick(s);" stale -
      "probe(s) would have shown the old verdict; converged after" -
      "advanceTick - do not assert immediately after apply")
  end

  /* assertions */
  do a over assertions
    if a["kind"] = "flow" then do
      now = self~verdictOf(a)
      ok = now~word(1) = a["want"]
      x = self~record(ok, a["name"], -
        "want" a["want"] "got" now "(before:" before[a["name"]]")")
    end
    else do
      auditText = cloud~audit~makestring("L", " | ")
      found = auditText~pos(a["needle"]) > 0
      ok = (a["want"] = "present" & found) | -
           (a["want"] = "absent" & \found)
      detail = "audit" a["want"] a["needle"]
      if found then detail = detail "- audit says:" auditText
      x = self~record(ok, a["name"], detail)
    end
  end

  /* idempotency: run it again, state must not move */
  if opts["checkIdempotent"] = 1 then do
    digest1 = self~modelDigest
    again = self~applyLines(lines, stopOnError, "rerun")
    digest2 = self~modelDigest
    if digest2 = digest1 then -
      x = self~record(.true, "idempotent", -
        "second run left digest" digest1 "unchanged")
    else -
      x = self~record(.false, "idempotent", -
        "non-idempotent: second run moved digest" digest1 "->" -
        digest2 "(duplicate rules? create-without-check?)")
    afterDigest = digest2
  end

  /* rollback plan from the journal delta */
  rollbackPlan = self~buildRollback
  reportLines~append("rollback plan" rollbackPlan~items "step(s):")
  do step over rollbackPlan
    reportLines~append("  rollback:" step)
  end
  return self~finish(before)

::method applyLines
  expose cloud reportLines
  use arg lines, stopOnError, label
  out = .directory~new
  out["okLines"] = 0; out["failedLine"] = 0
  out["failedText"] = ""; out["skipped"] = 0
  n = 0
  do l over lines
    n = n + 1
    s = l~strip
    if s = "" | s~left(1) = "#" then iterate
    if out["failedLine"] > 0, stopOnError then do
      out["skipped"] = out["skipped"] + 1
      reportLines~append(" " label n "SKIPPED" s)
      iterate
    end
    r = self~applyLine(s)
    reportLines~append(" " label n s "=> " r)
    if r~pos("REFUSED") > 0 | r~left(5) = "ERROR" then do
      if out["failedLine"] = 0 then do
        out["failedLine"] = n; out["failedText"] = s "=>" r
      end
    end
    else out["okLines"] = out["okLines"] + 1
  end
  return out

::method applyLine
  expose cloud
  use arg s
  select
    when s~left(5) = "rexx:" then -
      return self~applyRexx(s~substr(6)~strip)
    when s~word(1) = "aws" | s~word(1) = "az" | -
         s~word(1) = "gcloud" | s~word(1) = "oci" | -
         s~word(1) = "ibmcloud" then do
      if \cloud~hasMethod("cli") then -
        return "% REFUSED no-cli-for-provider" cloud~provider
      return cloud~cli(s)
    end
    otherwise return cloud~command(s)
  end

::method applyRexx
  /* ooRexx customer script; variable cloud is in scope. The
     journal and the probes are the evidence, not a return code. */
  expose cloud
  use arg code
  signal on syntax name rexxBad
  interpret code
  return "OK rexx" code
  rexxBad:
    return "ERROR rexx-syntax" condition("D")

::method buildRollback
  /* inverse of each journalled action since the snapshot,
     newest first. Unknown actions get a named manual step,
     never a silent omission. */
  expose cloud journalBefore
  plan = .array~new
  j = cloud~journal
  do i = j~items to journalBefore + 1 by -1
    entry = j[i]
    parse var entry seq "|t=" t "|" who "|" action
    plan~append(self~inverseOf(action))
  end
  return plan

::method inverseOf
  use arg action
  select
    when action~word(1) = "sg-rule" then do
      parse var action . name dir act proto cidr ports
      return "sg-delete-rule" name dir proto cidr ports
    end
    when action~word(1) = "sg-delete-rule" then do
      parse var action . name dir proto cidr ports
      return "sg-rule" name dir "allow" proto cidr ports
    end
    when action~word(1) = "create-sg" then -
      return "manual: delete security group" action~word(2) -
        "(no delete in model; remove its rules first)"
    when action~word(1) = "create-vpc" then -
      return "manual: delete vpc" action~word(2)
    when action~word(1) = "create-subnet" then -
      return "manual: delete subnet" action~word(2)
    when action~word(1) = "create-instance" then -
      return "manual: terminate instance" action~word(2)
    when action~word(1) = "attach-igw" then -
      return "detach-igw" action~word(2)
    when action~word(1) = "detach-igw" then -
      return "attach-igw" action~word(2) action~word(3)
    when action~word(1) = "add-route" then -
      return "manual: remove route" action~subword(2)
    when action~word(1) = "bucket-set-public" then -
      return "bucket-set-public" action~word(2) "private"
    otherwise return "manual: undo ["action"]"
  end

::method applyRollback
  /* run the generated plan (DSL steps only) and verify the
     digest returns to the snapshot. Manual steps are named. */
  expose cloud rollbackPlan beforeDigest reportLines results
  manual = 0
  do step over rollbackPlan
    if step~left(7) = "manual:" then do
      manual = manual + 1
      reportLines~append("  rollback SKIPPED" step)
    end
    else do
      r = cloud~command(step)
      reportLines~append("  rollback" step "=>" r)
    end
  end
  now = self~modelDigest
  if manual > 0 then -
    return self~record(.false, "rollback", manual -
      "manual step(s) not applied; digest" now "snapshot" beforeDigest)
  if now = beforeDigest then -
    return self~record(.true, "rollback", -
      "digest back to snapshot" beforeDigest)
  return self~record(.false, "rollback", -
    "digest" now "does not match snapshot" beforeDigest)

::method rollbackPlan
  expose rollbackPlan; return rollbackPlan~copy

::method passed
  expose results
  do r over results
    if r~left(4) = "FAIL" then return .false
  end
  return results~items > 0

::method finish
  expose reportLines results
  use arg before
  fails = 0
  do r over results; if r~left(4) = "FAIL" then fails = fails + 1; end
  verdict = "PASS"; if fails > 0 then verdict = "FAIL"
  reportLines~append("VERDICT" verdict "-" results~items -
    "assertion(s)," fails "failed")
  return reportLines~makestring("L", "0A"x)

::method report
  expose reportLines
  return reportLines~makestring("L", "0A"x)

::requires "Cloud.cls"
