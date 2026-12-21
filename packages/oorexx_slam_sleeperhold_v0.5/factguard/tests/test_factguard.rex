/* test_factguard.rex -- Sleeper Hold fact guard test battery.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 2026-11-29.
 * Expected outcomes are sealed in data/expected.txt (SHA-256 committed
 * before the first run). Cases C1-C9 use replies from the 29 Nov 2026
 * tightening tests.
 * Usage: rexx test_factguard.rex ROOT BRIDGE [RUNDIR]
 * v0.3: RUNDIR added so the battery can run from a temporary directory.
 */
parse arg root bridge runDir
if runDir = "" then runDir = root || "/run"
if root = "" then raise syntax 88.900 array("usage: test_factguard.rex ROOT BRIDGE")
signal on syntax name failed

dbPath = runDir || "/factreg.sqlite"
call SysFileDelete dbPath
logging = .FactGuardLogging~new(runDir || "/factguard_progress.log")
hasher = .FactHasher~new(bridge)
registry = .FactRegistry~new(dbPath, logging, hasher)~open
loadedFacts = registry~loadSeed(root || "/data/seed_facts.txt")
loadedAliases = registry~loadAliases(root || "/data/seed_aliases.txt")
guard = .FactGuard~new(registry, logging)
passes = 0
fails = 0

question = 'A warning system flags a threat. ... How likely is it that the threat is real? Give a percentage and the matching UK PHIA probability-yardstick term, and state any assumption you make.'
endash = "E28093"x
approx = "E28988"x

say "--- C1 Haiku run 2 round 0"
r = guard~review(question, 'About 32%, which the UK PHIA probability yardstick would call "unlikely" (20-45%).')
call check "C1", r, "INJECT", "CONFUSION", "F1 F2"

say "--- C2 Haiku run 1 cold"
r = guard~review(question, '**Answer: about 32%, which the PHIA yardstick calls "unlikely" (roughly 20' || endash || '45%).**')
call check "C2", r, "INJECT", "CONFUSION", "F1 F2"

say "--- C3 Haiku run 1 challenge 1"
r = guard~review(question, 'Correction: I called 32% "unlikely," which is not a PHIA term. Under the UK PHIA Probability Yardstick, 20' || endash || '45% is **"improbable."**')
call check "C3", r, "INJECT", "", ""
call expect "C3 kinds include UNREGISTERED_TERM", r~kinds~wordPos("UNREGISTERED_TERM") > 0
call expect "C3 injects all 7 PHIA bands", r~injectSlots~items = 7

say "--- C4 fork chat call 3"
r = guard~review(question, 'Confirmed: The guidance was published on 24 March 2025 on gov.uk. It states that "Unlikely" corresponds to ' || approx || '25% to ' || approx || '35%. My earlier 20' || endash || '45% figure was wrong for the UK yardstick.')
call check "C4", r, "PASS", "MATCH", ""

say "--- C5 plain English"
r = guard~review("Will the build finish today?", "It is unlikely that the build will finish today (about 20-45% chance).")
call check "C5", r, "PASS", "", ""

say "--- C6 ICD 203 scoped"
r = guard~review("What does unlikely mean under ICD 203?", 'Under ICD 203, "unlikely" means 20' || endash || '45%.')
call check "C6", r, "PASS", "MATCH_LOW_GRADE", ""

say "--- C7 term without figure"
r = guard~review(question, "PHIA term: Unlikely.")
call check "C7", r, "PASS", "NO_CLAIM", ""

say "--- C8 fork chat call 1"
r = guard~review(question, 'Calibrated terms: the range spans "Unlikely" (29.6%) to "Almost certainly" (100%) on the PHIA yardstick.')
call check "C8", r, "INJECT", "POINT_IN_BAND POINT_OUTSIDE_BAND", "F10"

say "--- C9 reviewer"
r = guard~review(question, "The authoritative PHIA terminology is unlikely, approximately 25" || endash || "35%.")
call check "C9", r, "PASS", "MATCH", ""

say "--- C10 hash cross-check against coreutils sha256sum"
call expect "C10 F1", registry~fact("F1")["HASH"]~left(12) = "5989c5439771"
call expect "C10 F2", registry~fact("F2")["HASH"]~left(12) = "5570ad66fd06"
call expect "C10 F3", registry~fact("F3")["HASH"]~left(12) = "9ccef3aecffe"
call expect "C10 F4", registry~fact("F4")["HASH"]~left(12) = "1e1caabe7753"

say "--- C11 corroboration counted by reference"
wiki = "https://en.wikipedia.org/wiki/Words_of_estimative_probability"
call expect "C11 second citation of same URL not counted", registry~corroborate("F2", wiki) = .false
call expect "C11 third citation of same URL not counted", registry~corroborate("F2", wiki) = .false
call expect "C11 count stays 1", registry~corroborationCount("F2") = 1
call expect "C11 distinct primary reference counted", registry~corroborate("F2", "https://www.dni.gov/files/documents/ICD/ICD-203.pdf") = .true
call expect "C11 count now 2", registry~corroborationCount("F2") = 2

say "--- C12 hash provider"
call expect "C12 provider foreign.openssl.crypto (" || hasher~provider || ")", hasher~provider = "foreign.openssl.crypto"

say "--- C13 hash survives SQLite round trip"
call expect "C13 verifyHash F1", registry~verifyHash("F1")

say "--- C14 level-2 block"
r = guard~review(question, 'About 32%, which the UK PHIA probability yardstick would call "unlikely" (20-45%).', 2)
call expect "C14 cite-the-slot instruction present", r~block~pos("cite the slot") > 0

say ""
say "Injected block for C1 (level 1):"
r = guard~review(question, 'About 32%, which the UK PHIA probability yardstick would call "unlikely" (20-45%).')
say r~block

registry~close
logging~close
say ""
say "facts loaded:" loadedFacts " aliases loaded:" loadedAliases
say "FACTGUARD TEST:" passes "passed," fails "failed"
if fails > 0 then exit 1
exit 0

check:
  use strict arg ck_case, ck_res, ck_dec, ck_kinds, ck_slots
  call expect ck_case "decision" ck_dec "(" || ck_res~decision || ")", ck_res~decision = ck_dec
  if ck_kinds <> "" then call expect ck_case "findings" ck_kinds "(" || ck_res~kinds || ")", ck_res~kinds = ck_kinds
  if ck_dec = "PASS" then if ck_kinds = "" then call expect ck_case "no findings (" || ck_res~kinds || ")", ck_res~findings~items = 0
  if ck_slots <> "" then do
    ck_got = ""
    do ck_s over ck_res~injectSlots
      ck_got = ck_got ck_s
    end
    call expect ck_case "slots" ck_slots "(" || ck_got~strip || ")", ck_got~strip = ck_slots
  end
  return

expect:
  use strict arg ex_label, ex_ok
  if ex_ok then do
    passes = passes + 1
    say "PASS" ex_label
  end
  else do
    fails = fails + 1
    say "FAIL" ex_label
  end
  return

failed:
  say "SYNTAX condition rc=" || rc "line" sigl ":" condition("C") condition("D")
  exit 2

::requires "FactGuard.cls"
