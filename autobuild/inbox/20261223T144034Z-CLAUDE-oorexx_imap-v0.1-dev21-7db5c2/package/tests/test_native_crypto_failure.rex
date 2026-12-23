/* Each run isolates process-global crypto provider state. */
parse arg scenario
if scenario == "" then scenario = "absent"
select
  when scenario == "absent" then do
    call mustRejectAbsent
    /* Unrestricted upstream fallback switch is not acceptable. */
    native = .CryptoForeignRuntimeInstaller~install
    call mustRejectAbsent
    native["target"]~close
  end
  when scenario == "missing" then do
    guard = .ImapNativeCryptoSwitch~install
    guard~broker~clear("crypto.sha256.digest/1")
    call mustRejectDigest
    guard~target~close
  end
  when scenario == "malformed" then do
    guard = .ImapNativeCryptoSwitch~install
    /* Simulate a broker completion whose result fails Crypto consumer validation. */
    request = .directory~new
    request["data_hex"] = guard~exactBytes("abc")
    attempt = guard~invokePure("crypto.sha256.digest/1",request)
    call mustRejectResult guard,attempt
    guard~target~close
  end
  when scenario == "replaced" then do
    guard = .ImapNativeCryptoSwitch~install
    .RuntimeImplementationSwitch~installBroker(.RuntimeImplementationBroker~new)
    call mustRejectAbsent
    call mustRejectDigest
    guard~target~close
  end
  otherwise raise syntax 88.900 array("Invalid failure scenario")
end
say "PASS fail-closed native guard" scenario
exit 0
mustRejectAbsent: procedure
  signal on syntax name good
  .ImapNativeCryptoSwitch~requireActive
  signal off syntax
  raise syntax 88.900 array("FAIL missing or substituted guard accepted")
good:
  return
mustRejectDigest: procedure
  signal on syntax name good
  digest = .SHA256~new("abc")~digest
  signal off syntax
  raise syntax 88.900 array("FAIL SHA256 silently fell back or substituted broker")
good:
  return
mustRejectResult: procedure
  use strict arg guard,attempt
  signal on syntax name good
  guard~rejectPureCompleted(attempt)
  signal off syntax
  raise syntax 88.900 array("FAIL consumer rejected result permitted fallback")
good:
  return
::requires "ImapNativeCrypto.cls"
