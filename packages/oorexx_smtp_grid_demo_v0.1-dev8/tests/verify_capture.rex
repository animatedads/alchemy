/* Independent receipt witness: native CMS verification of received bytes.
 * Architecture Tom Dyer; ChatGPT. Not a DKIM cryptographic verifier. */
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
if work="" then exit 2
original=readBytes(work||"/signed.eml")
captured=readBytes(work||"/capture.eml")
call check original<>"" & captured<>"","peer captured message"
call check captured~length>original~length,"relay added DKIM header"
call check captured~right(original~length)==original,"signed message unchanged byte for byte"
prefix=captured~left(captured~length-original~length)
call check prefix~left(15)=="DKIM-Signature:","DKIM header prepended"
call check prefix~pos("d=rasenfalcon.test")>0 & prefix~pos("s=fixture")>0,"expected DKIM signing domain and selector"
call check prefix~pos("0d0a0d0a"x)=0,"DKIM remains in outer header"
env=.SmtpEnvelope~new("<alice@rasenfalcon.test>"); env~addRecipient("<someone@example.test>")
verifier=.OpenSslSmimeMessageSignatureVerifier~new(work||"/ca.pem")
r=verifier~inspect(.SmtpMessage~new(env,captured),"alice@rasenfalcon.test")
call check r~ok,"native CMS verification result"
call check r~value~verified & verifier~verifiedOperations=1,"received CMS verified with expected identity"
verifier~close
say "INDEPENDENT_LOOPBACK_PEER PASS: exact signed bytes with DKIM over STARTTLS"
exit 0
readBytes: procedure
 use strict arg path
 s=.stream~new(path)
 if s~open("read binary")<>"READY:" then do; say "FAIL cannot read capture" path; exit 1; end
 bytes=s~charIn(1,s~chars); s~close
 return bytes
check: procedure
 use strict arg ok,label
 if \ok then do; say "FAIL" label; exit 1; end
 say "PASS" label
 return
::requires "SmtpCryptoProfile.cls"
::requires "SmtpOpenSslSmimeVerifier.cls"
