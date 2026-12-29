/* unit_digest.rex -- no OpenSSL, no digest: a clear error, and never the slow way.
 *  This program does not load RulesCrypto.cls, and that is the test.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
fails = 0
do n over .array~of(0, 3, 70000)
  call check "DG01" n, try(copies("a", n))
end
r = .array~new; address system 'CORNERMAN_CRYPTO_BRIDGE=/nowhere/bridge rexx tests/check_crypto.rex 2>&1' with output using (r)
t = r~toString("L", " "); call check "DG02 RulesCrypto without a bridge", rc \= 0 & t~pos("no bridge at /nowhere/bridge") > 0 & t~pos("PASS") = 0
say "DIGEST" fails "FAIL"; exit fails > 0
check:
  use arg name, ok; if ok then say name "PASS"; else do; fails = fails + 1; say name "FAIL"; end; return
try: procedure
  use arg text; signal on syntax; x = .RulesDigest~of(text); return .false
syntax:
  return condition("O")~message~pos("needs OpenSSL") > 0
::requires "RulesDigest.cls"
