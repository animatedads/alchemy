#!/usr/bin/env rexx
/* lease_probe.rex - run by tests/stage3.rex under the namespace: Estate
 * Jobs' use of Job-to-Node, without nodes.  Prints PASS or FAIL per check.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */
parse arg root work .
/* epoch milliseconds need more than the default nine digits */
numeric digits 20
config = .EstateConfig~new(root)
ignore = .EstateCrypto~install(config)
key = work || "/lease.key"
journal = work || "/placements.journal"
call SysFileDelete key
call SysFileDelete journal
fails = 0
pl = .EstatePlacements~new(key, journal, "decider")
call check pl~proof~publicHex~length = 64, "an Ed25519 lease key was made"
mode = SysStat(key, "P")
call check mode == "-rw-------", "the lease key has mode 600 (" || mode || ")"

call check pl~observe(advert("pc", 1000, 1, .array~of("PYTHON_BRIDGE")), 6), "capacity advert of pc observed"
call check pl~observe(advert("pc2", 2000, 1, .array~of("PYTHON_BRIDGE")), 6), "capacity advert of pc2 observed"
kind = .EstateUnitKind~new("COUNT", .array~of("PYTHON_BRIDGE"), 64, 128, "", .true)
req = pl~request("plan-a", "count-1", kind)
d = pl~place(req, .array~of("pc"), 60)
call check d~placed & d~lease~nodeId == "pc", "placed on the only candidate, pc (" || d~code || ")"
lease = d~lease
t = .EstatePlacements~encode(lease)
pub = pl~proof~publicHex
now = .EstateClock~nowMs
call check .EstateLeaseCheck~reason(t, pub, "pc", "plan-a/count-1", now, 0) == "", "pc accepts its own lease"
call check .EstateLeaseCheck~reason(t, pub, "pc2", "plan-a/count-1", now, 0) \== "", "pc2 refuses a lease for pc"
call check .EstateLeaseCheck~reason(t, pub, "pc", "plan-a/count-2", now, 0) \== "", "a lease for another unit is refused"
forged = t~copy
forged["expiresEpochMs"] = forged["expiresEpochMs"] + 3600000
call check .EstateLeaseCheck~reason(forged, pub, "pc", "plan-a/count-1", now, 0)~pos("signature") > 0, "a lease with its expiry altered fails the signature"
other = .EstateLeaseProof~new("11" ~copies(32))
call check .EstateLeaseCheck~reason(t, other~publicHex, "pc", "plan-a/count-1", now, 0)~pos("signature") > 0, "a lease checked with another key fails"
call check .EstateLeaseCheck~reason(t, pub, "pc", "plan-a/count-1", lease~expiresEpochMs + 5000, 1000)~pos("expired") > 0, "an expired lease is refused after the allowance"
w = .EstateLeaseCheck~reason(t, pub, "pc", "plan-a/count-1", lease~expiresEpochMs + 500, 1000)
call check w == "", "an expired lease is still accepted within the allowance" w

d2 = pl~place(req, .array~of("pc", "pc2"), 60)
call check \d2~placed & d2~code == "ACTIVE_PLACEMENT_EXISTS", "a second placement of the same unit is refused (" || d2~code || ")"

/* a restarted decider */
pl2 = .EstatePlacements~new(key, journal, "decider")
rr = pl2~restore
call check rr~ok & rr~restored = 1, "the journal restores one current lease (" || rr~code rr~restored || ")"
cur = pl2~current("plan-a/count-1")
call check cur \== .nil, "after restart the unit's owner is known"
if cur \== .nil then call check cur~placementId == lease~placementId & cur~signature == lease~signature, "after restart it is the same signed lease"
call check pl2~observe(advert("pc", 1000, 2, .array~of("PYTHON_BRIDGE")), 6), "a new capacity observation of pc"
call check pl2~observe(advert("pc2", 2000, 2, .array~of("PYTHON_BRIDGE")), 6), "a new capacity observation of pc2"
r = pl2~renew(cur, req, 60)
call check r~placed & r~lease~renewalSequence = 1, "renewed after restart (" || r~code || ")"
renewed = r~lease
call check .EstateLeaseCheck~reason(.EstatePlacements~encode(renewed), pub, "pc", "plan-a/count-1", .EstateClock~nowMs, 0) == "", "the renewed lease checks"
call check pl2~release(renewed), "released"
call check pl2~current("plan-a/count-1") == .nil, "no owner after release"
d3 = pl2~place(req, .array~of("pc2"), 60)
call check d3~placed & d3~lease~nodeId == "pc2" & d3~lease~ownershipEpoch = 2, "placed again on pc2 with ownership epoch 2 (" || d3~code || ")"

/* the MI restarts: a new capability generation ends its leases */
call check pl2~observe(advert("pc2", 3000, 3, .array~of("PYTHON_BRIDGE")), 6), "pc2 restarted (capability generation 3000)"
r2 = pl2~renew(d3~lease, req, 60)
call check \r2~placed, "a lease from before an MI restart does not renew (" || r2~code || ")"

/* hard eligibility is Job-to-Node's */
gpu = .EstateUnitKind~new("GPU", .array~of("INTEL_NPU"), 64, 128, "", .false)
d4 = pl2~place(pl2~request("plan-a", "gpu-1", gpu), .array~of("pc", "pc2"), 60)
call check \d4~placed & d4~code == "NO_ELIGIBLE_NODE", "a unit needing an ability no MI has is not placed (" || d4~code || ")"
wg = .EstateUnitKind~new("WG", .array~new, 64, 128, "NEWYORK1-CORPUS", .false)
d5 = pl2~place(pl2~request("plan-a", "wg-1", wg), .array~of("pc", "pc2"), 60)
call check \d5~placed, "a unit for a workgroup no MI is in is not placed (" || d5~code || ")"

/* rebase: 300 finished units and one still running */
pl3 = .EstatePlacements~new(key, journal || ".r", "decider")
call check pl3~observe(advert("pc", 5000, 1, .array~new), 600), "rebase: an MI for 300 units"
plain = .EstateUnitKind~new("COUNT")
do i = 1 to 300
  d = pl3~place(pl3~request("plan-r", "u-" || i, plain), .array~of("pc"), 600)
  if i < 300 then ignore = pl3~release(d~lease)
end
running = d~lease
big = pl3~journalBytes
out = pl3~rebase(.array~of("plan-r/u-300"))
call check out[2] < big % 50 & out[3] = 1 & out[4] = 1, "rebase: journal from" big "to" out[2] "bytes, 1 epoch and 1 lease kept"
d = pl3~place(pl3~request("plan-r", "u-301", plain), .array~of("pc"), 600)
call check d~placed & d~lease~placementId == "PLACE-301-plan-r/u-301", "rebase: the placement sequence continues (" || d~lease~placementId || ")"
pl4 = .EstatePlacements~new(key, journal || ".r", "decider")
rr = pl4~restore
call check rr~ok & rr~restored = 2, "rebase: a restart restores the running lease and the new one (" || rr~code rr~restored || ")"
cur = pl4~current("plan-r/u-300")
call check cur \== .nil, "rebase: the running unit's lease survived"
if cur \== .nil then call check cur~signature == running~signature, "rebase: it is the same signed lease"
d2 = pl4~place(pl4~request("plan-r", "u-300", plain), .array~of("pc"), 600)
call check d2~code == "ACTIVE_PLACEMENT_EXISTS", "rebase: the running unit still has one owner (" || d2~code || ")"
call SysFileDelete journal || ".r"

ignore = SysChmod(key, "rw-r--r--")
signal on syntax name modeRefused
ignore = .EstatePlacements~new(key, journal, "decider")
call check .false, "a lease key with mode 644 is refused"
signal afterMode
modeRefused:
call check .true, "a lease key with mode 644 is refused"
afterMode:
signal off syntax
call SysFileDelete key
call SysFileDelete journal

/* dev9: a key issued by the grid commissioning (REQ-00009427) is read,
   never made, and refused unless it is a regular owner-only file */
issuedKey = work || "/issued-lease-signing.key"
call SysFileDelete issuedKey
call expectRefused issuedKey, "missing", "an issued key that is missing refuses the start (none is made)"
call check \SysFileExists(issuedKey), "... and no key was made in its place"
ignore = .EstateFs~writePrivate(issuedKey, .EstateFs~randomHex(32))
pi = .EstatePlacements~new(issuedKey, journal || ".i", "decider", .true)
call check pi~proof~publicHex~length = 64, "an issued owner-only key is used as it is"
link = work || "/issued-link.key"
call SysFileDelete link
ignore = SysSymlink(issuedKey, link)
call expectRefused link, "symbolic link", "an issued key that is a symbolic link is refused"
ignore = SysChmod(issuedKey, "rw-r--r--")
call expectRefused issuedKey, "mode", "an issued key readable by others is refused"
call SysFileDelete link
call SysFileDelete issuedKey
call SysFileDelete journal || ".i"
say "LEASES" fails
exit fails > 0

advert: procedure
  use arg mi, gen, seq, abilities
  p = .table~new
  p["mi"] = mi
  p["capGen"] = gen
  p["obsSeq"] = seq
  p["abilities"] = abilities
  p["workgroup"] = ""
  p["arch"] = "X86_64"
  p["memTotalMB"] = 8192
  p["memFreeMB"] = 4096
  p["diskTotalMB"] = 100000
  p["diskFreeMB"] = 50000
  p["cpus"] = 4
  p["runners"] = 2
  p["unitsRunning"] = 0
  return p

expectRefused: procedure expose fails journal
  use arg path, word, label
  signal on syntax name refusedOk
  ignore = .EstatePlacements~new(path, journal || ".i", "decider", .true)
  call check .false, label
  return
refusedOk:
  call check condition("O")~additional[1]~pos(word) > 0, label "(" || condition("O")~additional[1]~left(70) || ")"
  return

check: procedure expose fails
  use arg ok, label
  if ok then say "PASS" label
  else do
    say "FAIL" label
    fails += 1
  end
  return

sh: procedure
  use arg cmd
  out = .array~new
  address system cmd with output using (out) error using (.array~new)
  return out~makeString("L", " ")~strip

::requires "EstateLeases.cls"
::requires "EstateCrypto.cls"
::requires "EstateApp.cls"
::requires "EstateKit.cls"
::requires "rxunixsys" LIBRARY
