/* crypto_check.rex - the interpreter's SHA-256 runs through the Foreign Runtime.
 * Architecture: Tom Dyer. This test: Claude (Fable 5.2), 24 December 2026.
 * Estate rule: all crypto that crypto supports through the Foreign Runtime uses it;
 * the pure ooRexx classes are the fallover. This test FAILS on the fallover, so it
 * needs oorexx_crypto, runtime_reference and oorexx_foreign_runtime on REXX_PATH
 * and their libraries on LD_LIBRARY_PATH, as integration.json sets them. */
failures = 0
engine = .CppEngine~new
report = engine~digestProviderReport
say "engine:" report["engine"]
say "foreignRuntimeAccelerator:" report["foreignRuntimeAccelerator"]
if report["falloverReason"] \== "" then say "fallover reason:" report["falloverReason"]
if report["foreignRuntimeAccelerator"] \= 1 then do
  say "FAIL the Foreign Runtime provider is not in use"
  failures += 1
end
digest = engine~sha256Hex("abc")
if digest \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then do
  say "FAIL sha256 of abc is" digest
  failures += 1
end
else say "ok sha256 known answer"
big = copies("0123456789abcdef", 65536)
call time "R"
bigDigest = engine~sha256Hex(big)
seconds = time("E")
say "sha256 of 1 MiB:" bigDigest "in" seconds "s"
if bigDigest \== "aca1cd027e979588d14b877b7b0cb8585ad9fec599eb45801992ee5382b3760f" then do
  say "FAIL sha256 of 1 MiB is wrong"
  failures += 1
end
else say "ok sha256 of 1 MiB"
session = engine~recordSession("int main(){int x=1; x=x+1; std::cout<<x; return x;}")
frozen = engine~freezeSession(session)
thawed = engine~thawSession(frozen)
if thawed["status"] \== "finished" | thawed["output"] \= 2 then do
  say "FAIL thaw gave" thawed["status"] thawed["output"]
  failures += 1
end
else say "ok freeze and thaw"
refused = 0
signal on syntax name altered
engine~thawSession(changestr("output-hex 32", frozen, "output-hex 39"))
signal off syntax
after:
if \refused then do
  say "FAIL an altered freeze was accepted"
  failures += 1
end
else say "ok altered freeze refused"
say failures "failures"
exit failures > 0
altered:
  refused = 1
  signal after
::requires "CppInterpreter.cls"
