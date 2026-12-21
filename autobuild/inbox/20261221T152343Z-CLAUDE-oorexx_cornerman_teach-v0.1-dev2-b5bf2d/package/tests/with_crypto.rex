/* with_crypto.rex -- run one Cornerman Teach test with the estate crypto (Foreign Runtime, as Cornerman's
 * CmCrypto~install) and with no shell: every Teach and Cornerman package the test loads gets a Security
 * Manager refusing COMMAND (Cornerman's own NoShellGuard).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026.
 * Usage: rexx tests/with_crypto.rex tests/<test>.rex [arguments]                                      */
parse arg test rest
state = .CmCrypto~install
if state \== .CmCrypto~PROVIDER then do
  say 'FAIL Crypto Foreign Runtime provider not installed:' .CmCrypto~reason
  exit 1
end
say 'crypto provider installed:' state
r = .Routine~newFile(test)
parse source . . me
here = filespec('location', me)
here = here~left(here~length - 1)
here = filespec('location', here)
guard = .CmNoShellGuard~new
n = guard~installUnder(r~package, here)
say 'GUARD installed on' n 'Teach packages'
x = r~callWith(.array~of(rest~strip))
say 'GUARD refused' guard~refused~items || guard~listText
if guard~refused~items > 0 then exit 1
exit x
::requires 'CornermanCrypto.cls'
::requires 'NoShellGuard.cls'
