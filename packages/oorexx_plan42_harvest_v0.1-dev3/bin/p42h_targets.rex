#!/usr/bin/env rexx
/* p42h_targets.rex -- pin and verify the plan42 harvest target list
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * Usage:
 *   rexx p42h_targets.rex <targets.json> <out.verified.json> <workdir> [logfile]
 */
parse arg targetsPath outPath workDir logPath
signal on syntax name crashed
if targetsPath = "" | outPath = "" | workDir = "" then do
  say "usage: rexx p42h_targets.rex <targets.json> <out.verified.json> <workdir> [logfile]"
  exit 2
end
.P42hShell~run("mkdir -p" .P42hShell~q(workDir))
logging = .P42hLogging~new("plan42-harvest-targets", logPath)
hasher = .P42hHasher~new
say "p42h_targets" .P42hTargets~module_version "hasher:" hasher~providerNote
manifest = .P42hJson~parseFile(targetsPath)
verifier = .P42hTargets~new(manifest, logging, hasher, workDir)
verified = verifier~verifyAll

out = .directory~new
out["schema"] = "plan42.harvest.targets.verified/1"
out["source"] = targetsPath
out["source_sha256"] = hasher~sha256(.P42hShell~readText(targetsPath))
out["verified_at"] = date("S") || "T" || time("N")
out["tool"] = "p42h_targets.rex" .P42hTargets~module_version
out["hasher"] = hasher~providerNote
out["credits"] = manifest["credits"]
out["licence_policy"] = manifest["licence_policy"]
out["targets"] = verified
counts = .directory~new
do v over verified
  s = v["status"]
  if \counts~hasIndex(s) then counts[s] = 0
  counts[s] = counts[s] + 1
end
out["status_counts"] = counts
.P42hShell~writeText(outPath, .P42hJson~encode(out) || "0a"x)
line = ""
do s over counts~allIndexes~sort
  line = line s"="counts[s]
end
say "p42h_targets done:" verified~items "targets;" line
logging~close
exit 0

crashed:
  c = condition("O")
  say "p42h_targets SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  if c \== .nil then say "  " c["MESSAGE"]
  exit 1

::requires "P42hTargets.cls"
::requires "P42hSupport.cls"
