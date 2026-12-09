/* Host-only launch wrapper for Cornerman's accepted loopback peer.
 * It installs and verifies native crypto before entering that existing fixture. */
parse arg fixture args
if fixture="" | args="" then exit 2
.SmtpCryptoProfile~install
say "PASS peer native crypto profile"
r=.Routine~newFile(fixture)
return r~call(args)
::requires "SmtpCryptoProfile.cls"
