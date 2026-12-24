#!/usr/bin/env rexx
/* p42h_pins_corpus.rex -- write the sphere corpus of target pins from
 * targets.verified.json, so other chats read the pins from the sphere
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * Usage: rexx p42h_pins_corpus.rex <targets.verified.json> <corpus.json> <sphere version>
 */
parse arg verifiedPath corpusPath version
signal on syntax name crashed
if verifiedPath = "" | corpusPath = "" | version = "" then do
  say "usage: rexx p42h_pins_corpus.rex <targets.verified.json> <corpus.json> <sphere version>"
  exit 2
end
verified = .P42hJson~parseFile(verifiedPath)
records = .array~new
do v over verified["targets"]
  r = .directory~new
  r["topic"] = "pin"
  r["target"] = v["id"]
  r["family"] = v["family"]
  r["language"] = v["language"]
  r["tier"] = v["tier"]
  r["repo"] = v["repo"]
  r["tag"] = .P42hJson~str(v["tag"])
  r["commit"] = v["commit"]
  r["commit_date"] = v["commit_date"]
  r["licence"] = v["licence_ids"]
  r["gate"] = v["gate"]
  r["status"] = v["status"]
  r["scope"] = v["scope"]
  r["flags"] = v["flags"]
  if v~hasIndex("excluded") then r["excluded"] = v["excluded"]
  else r["why"] = v["why"]
  records~append(r)
end
corpus = .directory~new
corpus["kind"] = "corpus"
corpus["id"] = "plan42-harvest.target-pins"
corpus["title"] = "Target pins: tag, commit, licence and gate for every entry"
corpus["sphere"] = "plan42-harvest"
corpus["version"] = .P42hJson~str(version)
corpus["source"] = verified["source"]
corpus["verified_at"] = verified["verified_at"]
corpus["tool"] = verified["tool"]
corpus["records"] = records
.P42hShell~writeText(corpusPath, .P42hJson~encode(corpus) || "0a"x)
say "p42h_pins_corpus:" records~items "records ->" corpusPath
exit 0

crashed:
  say "p42h_pins_corpus SYNTAX rc=" || rc "line=" || sigl "condition=" || condition("C") "description=" || condition("D")
  exit 1

::requires "P42hSupport.cls"
