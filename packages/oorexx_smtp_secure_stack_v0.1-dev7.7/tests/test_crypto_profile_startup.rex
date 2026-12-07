/* Host composition fails closed before provider installation, then proves
 * the actual Crypto v0.8.5 Foreign Runtime provider. */
if .RuntimeImplementationSwitch~broker<>.nil then exit 2
signal on syntax name expected
.SmtpCryptoProfile~requireAcceleration
say "FAIL missing accelerated provider admitted"
exit 1
expected:
signal off syntax
installed=.SmtpCryptoProfile~install
if \ .SmtpCryptoProfile~requireAcceleration then exit 1
if installed["target"]~providerId<>"foreign.openssl.crypto" then exit 1
installed["target"]~close
.RuntimeImplementationSwitch~reset
say "test_crypto_profile_startup: PASS"
exit 0
::requires "SmtpCryptoProfile.cls"
