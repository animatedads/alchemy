#!/usr/bin/env rexx
/* pair_probe.rex - dev9: each unit as an RTO2 LIVE/SPARE pair under
 * Job-to-Node leases (standing rule 4), without nodes.  Run under the
 * namespace by tests/stage3.rex; prints PASS or FAIL per check and
 * "PAIRS <fails>".
 *
 * Five MIs at four sites in two jurisdictions:
 *   lon1, lon2  site UK-LONDON     GB
 *   edi         site UK-EDINBURGH  GB
 *   nyc         site US-NEWYORK    US
 *   sjc         site US-SANJOSE    US
 * Checks: the SPARE is never at the LIVE's site; a GB unit never touches a
 * US MI, not for its LIVE, its SPARE or its recovery; with only one GB site
 * a GB unit is not placed (RECOVERY_UNAVAILABLE) rather than widened;
 * promotion raises the ownership epoch, which is the epoch RTO2 promotes
 * the SPARE at, and fences the deposed LIVE; a decider restart keeps both
 * halves.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */
parse arg root work .
numeric digits 20
config = .EstateConfig~new(root)
ignore = .EstateCrypto~install(config)
key = work || "/pair.key"
journal = work || "/pairs.journal"
call SysFileDelete key
call SysFileDelete journal
fails = 0
sites = .directory~new
sites["lon1"] = "uk-london GB"; sites["lon2"] = "uk-london GB"; sites["edi"] = "uk-edinburgh GB"
sites["nyc"] = "us-newyork US"; sites["sjc"] = "us-sanjose US"
all = .array~of("lon1", "lon2", "edi", "nyc", "sjc")

pl = .EstatePlacements~new(key, journal, "decider")
do mi over all
  ignore = pl~observe(advert(mi, 1000, 1), 60)
end
call check pl~siteOf("lon2") == "UK-LONDON" & pl~siteOf("nyc") == "US-NEWYORK", "sites learnt from the capacity adverts"

uk = .EstateUnitKind~new("UKCOUNT", .array~new, 64, 64, "", .false, .array~of("GB"))
any = .EstateUnitKind~new("COUNT")

/* 1. a GB unit: both halves in GB, at two sites */
d = pl~placePair("p1", "u1", uk, .array~of("lon1"), all, 60)
call check d["code"] == "PAIR_PLACED", "GB unit placed as a pair (" || d["code"] d["detail"] || ")"
if d["code"] == "PAIR_PLACED" then do
  call check d["live"]~nodeId == "lon1", "its LIVE is on lon1"
  call check d["spare"]~nodeId == "edi", "its SPARE is on edi, the only GB MI at another site (" || d["spare"]~nodeId || ")"
  call check d["live"]~jobId == "p1/u1#LIVE" & d["spare"]~jobId == "p1/u1#SPARE", "each half has its own lease"
  call check d["epoch"] = d["live"]~ownershipEpoch & d["epoch"] >= 1, "the pair's epoch is the LIVE lease's ownership epoch (" || d["epoch"] || ")"
  p1live = d["live"]; p1spare = d["spare"]; p1epoch = d["epoch"]
end

/* 2. many GB units, any LIVE allowed: never a US MI */
us = 0; same = 0
do i = 1 to 12
  d = pl~placePair("p2", "u" || i, uk, all, all, 60)
  if d["code"] \== "PAIR_PLACED" then iterate
  if word(sites[d["live"]~nodeId], 2) \== "GB" | word(sites[d["spare"]~nodeId], 2) \== "GB" then us += 1
  if word(sites[d["live"]~nodeId], 1) == word(sites[d["spare"]~nodeId], 1) then same += 1
end
call check us = 0, "12 GB units offered every MI: no half on a US MI"
call check same = 0, "12 GB units: no SPARE at its LIVE's site"

/* 3. an unrestricted unit may use the US MIs */
d = pl~placePair("p3", "u1", any, .array~of("nyc"), all, 60)
call check d["code"] == "PAIR_PLACED" & d["live"]~nodeId == "nyc", "an unrestricted unit runs on nyc (" || d["code"] || ")"
if d["code"] == "PAIR_PLACED" then call check d["spare"]~nodeId \== "nyc" & word(sites[d["spare"]~nodeId], 1) \== "us-newyork", "its SPARE is at another site (" || d["spare"]~nodeId || ")"

/* 4. only one GB site on offer: not placed, not widened, nothing held */
d = pl~placePair("p4", "u1", uk, .array~of("lon1"), .array~of("lon2", "nyc", "sjc"), 60)
call check d["code"] == "RECOVERY_UNAVAILABLE", "GB unit with no second GB site: RECOVERY_UNAVAILABLE (" || d["code"] || ")"
call check pl~current("p4/u1#LIVE") == .nil & pl~current("p4/u1#SPARE") == .nil, "... and no lease is left held for it"
d = pl~placePair("p4", "u2", uk, .array~of("nyc"), all, 60)
call check d["code"] \== "PAIR_PLACED", "a GB unit offered only a US MI for its LIVE is not placed (" || d["code"] || ")"

/* 5. an MI with no known site cannot be anyone's SPARE */
ignore = pl~observe(advertAt("ghost", 1000, 1, "", "GB"), 60)
d = pl~placePair("p5", "u1", uk, .array~of("lon1"), .array~of("ghost"), 60)
call check d["code"] == "RECOVERY_UNAVAILABLE", "an MI that names no site is not a failure domain (" || d["code"] || ")"

/* 6. the LIVE of p1/u1 is lost: its SPARE is promoted */
if symbol("p1live") == "VAR" then do
  pr = pl~promotePair("p1", "u1", uk, .array~of("lon2", "nyc", "sjc"), 60)
  call check pr["code"] == "PROMOTED", "promotion with a new SPARE (" || pr["code"] pr["detail"] || ")"
  if pr["live"] \== .nil then do
    call check pr["live"]~nodeId == p1spare~nodeId, "the new LIVE is the old SPARE's MI," p1spare~nodeId
    call check pr["epoch"] > p1epoch, "the epoch rose from" p1epoch "to" pr["epoch"]
    call check pl~current("p1/u1#LIVE")~placementId == pr["live"]~placementId, "the new LIVE lease is the current one"
  end
  if pr["spare"] \== .nil then call check pr["spare"]~nodeId == "lon2", "the new SPARE is lon2: GB, and not at edi's site (" || pr["spare"]~nodeId || ")"

  /* the same epoch drives RTO2: the SPARE's AlchemyClusteredApp promotes at it, and not again */
  j = .RTO2CountJob~new("p1/u1", p1spare~nodeId, "SPARE", .nil)
  ignore = j~negotiateRole("REPLAY", p1epoch)
  call check j~promote(pr["epoch"]), "RTO2: the SPARE promotes at the lease epoch" pr["epoch"]
  call check j~resolvedRole == "ACTIVE" & j~activationEpoch = pr["epoch"], "RTO2: it is ACTIVE at epoch" j~activationEpoch
  call check \j~promote(p1epoch), "RTO2: the old epoch" p1epoch "cannot take it back"
  old = .RTO2CountJob~new("p1/u1", p1live~nodeId, "ACTIVE", .nil)
  ignore = old~negotiateRole("ACTIVE", p1epoch)
  call check old~activationEpoch < j~activationEpoch, "RTO2: the deposed LIVE's epoch is below the new LIVE's, so its envelopes are fenced"

  /* 7. lost again, with no other GB site free: it goes on, unprotected */
  pr2 = pl~promotePair("p1", "u1", uk, .array~of("nyc", "sjc"), 60)
  call check pr2["code"] == "PROMOTED_UNPROTECTED", "a second loss with only US MIs free: PROMOTED_UNPROTECTED, never widened (" || pr2["code"] || ")"
  if pr2["live"] \== .nil then call check word(sites[pr2["live"]~nodeId], 2) == "GB" & pr2["epoch"] > pr["epoch"], "the LIVE is still in GB, at epoch" pr2["epoch"]
  pr3 = pl~promotePair("p1", "u1", uk, all, 60)
  call check pr3["code"] == "NO_SPARE", "with no SPARE there is nothing to promote (" || pr3["code"] || ")"
end

/* 8. a decider restart keeps both halves of a pair */
d = pl~placePair("p8", "u1", uk, .array~of("edi"), all, 60)
pl2 = .EstatePlacements~new(key, journal, "decider")
rr = pl2~restore
call check rr~ok, "the journal restores (" || rr~code rr~restored || ")"
lv = pl2~current("p8/u1#LIVE"); sp = pl2~current("p8/u1#SPARE")
call check lv \== .nil & sp \== .nil, "after a restart both halves of p8/u1 have their owners"
if lv \== .nil & d["code"] == "PAIR_PLACED" then call check lv~signature == d["live"]~signature & sp~signature == d["spare"]~signature, "the same signed leases"

/* 9. a rebase interrupted after deleting the old journal is completed */
part = journal || ".rebase"
ignore = SysFileMove(journal, part)
pl3 = .EstatePlacements~new(key, journal, "decider")
rr = pl3~restore
call check rr~ok & SysFileExists(journal) & \SysFileExists(part), "an interrupted rebase is completed on restore (" || rr~code || ")"
call check pl3~current("p8/u1#LIVE") \== .nil, "... with the pair's leases intact"

call SysFileDelete key
call SysFileDelete journal
say "PAIRS" fails
exit fails > 0

advert: procedure expose sites
  use arg mi, gen, seq
  return advertAt(mi, gen, seq, word(sites[mi], 1), word(sites[mi], 2))

advertAt: procedure
  use arg mi, gen, seq, site, jur
  p = .table~new
  p["mi"] = mi; p["capGen"] = gen; p["obsSeq"] = seq
  p["abilities"] = .array~new; p["workgroup"] = ""; p["site"] = site
  p["jurisdictions"] = .array~of(jur)
  p["arch"] = "X86_64"; p["memTotalMB"] = 8192; p["memFreeMB"] = 4096
  p["diskTotalMB"] = 100000; p["diskFreeMB"] = 50000; p["cpus"] = 4
  p["runners"] = 4; p["unitsRunning"] = 0
  return p

check: procedure expose fails
  use arg ok, label
  if ok then say "PASS" label
  else do
    say "FAIL" label
    fails += 1
  end
  return

::requires "EstateLeases.cls"
::requires "EstateCrypto.cls"
::requires "EstateApp.cls"
::requires "RTO2CountJob.cls"
