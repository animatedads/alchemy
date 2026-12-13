/* Estate Jobs regression: update and snapshot exact bytes across the promotion
 * boundary, retain independent streams, and keep the opened provider pinned. */
wasm = value("CRYPTO_WASM",,"ENVIRONMENT"); loader = value("CRYPTO_WASM_LOADER",,"ENVIRONMENT")
if wasm == "" then raise syntax 88.900 array("set CRYPTO_WASM and CRYPTO_WASM_LOADER")
installed=.CryptoWasmRuntimeInstaller~install(wasm, loader)
broker=installed["broker"]
block=copies('00610062ff00010203'x,7281)||'fe0102ff000102'x
call eq 65536,block~length,"test fixture"
h=.SHA256~new(block)
call eq '020e097777b34107e8a690c201a6ed9f14e1d0d001dfb054e49fae53e49e2665',h~digest,"exact boundary one-shot"
h~update('00'x)
call eq 'wasm.openssl.crypto',h~streamProviderId,"incremental provider identity"
call eq 'crypto.sha256.stream.open/1',broker~lastEvidence~operationId,"incremental broker operation"
call eq 'COMPLETED',broker~lastEvidence~outcomeCode,"incremental broker outcome"
call eq '4db468f8b968db8ca7d3d16058544279ff1f49c801a2d731d154d6f49db38aba',h~digest,"threshold crossing"
call eq h~digest,h~digest,"non-destructive digest"
other=.SHA256~new(copies('b',65537))
call eq '00056d4dbd0981b55e459d5b86bd544d5871ca666787e16992d56df358d1ea07',other~digest,"independent large constructor"
other~close
other~close
call checkClosed other
/* A closed target, swapped broker, or disabled switch must not destroy the
 * state already committed to a resident stream. */
installed["target"]~close
.RuntimeImplementationSwitch~reset
.CryptoLibraryBuild~referenceSwitch=.nil
h~update("")
call eq '4db468f8b968db8ca7d3d16058544279ff1f49c801a2d731d154d6f49db38aba',h~digest,"pinned stream after provider close"
h~update(block)
call eq "0fd7610aa33e7c6bb52558bccecf68b30f8047b5b3b2ca82038311904ef21a57",h~digest,"pinned update after digest and provider close"
h~close
/* Native fallback when stream support is not available, before consuming
 * bytes; repeated digest and update must also be correct in portable code. */
/* WASM equivalent of the missing bridge: an API object without the module */
installed=.CryptoWasmRuntimeInstaller~install(wasm, loader, , , , .js~newObject(.Directory~new))
h=.SHA256~new(copies('a',65536))
h~update("a")
call eq "",h~streamProviderId,"no native stream provider"
call eq '008ffc88d3c96a9f307524eb361e47c5222a887fc45fa0c1fb8d429c5c23b430',h~digest,"portable bounded fallback"
call eq h~digest,h~digest,"portable repeated digest"
h~update("b")
call eq 'ae0e20072c614d4a0794457848db2945a5e1446a034785d1041bcb8ff776136d',h~digest,"portable update after digest"
h~close
.RuntimeImplementationSwitch~reset
.CryptoLibraryBuild~referenceSwitch=.nil
say "PASS SHA-256 incremental native stream, affinity, exact bytes and fallback"
exit 0
eq: procedure
  use strict arg expected,actual,label
  if expected \== actual then raise syntax 88.900 array("FAILED "||label||" expected="||expected||" actual="||actual)
  return
checkClosed: procedure
  use strict arg h
  signal on syntax name rejected
  h~update("not accepted")
  signal off syntax
  raise syntax 88.900 array("FAILED update accepted after close")
rejected:
  return
::requires "CryptoWasmRuntimeProvider.cls"
