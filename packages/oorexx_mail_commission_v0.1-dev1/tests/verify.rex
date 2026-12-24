/* verify.rex MAIL CA ADDRESS | LOGIN SENDERS USERS ADDRESS PASSWORD BRIDGES -- the mail server's own classes read what the tool made.
 * Claude (Opus 5.6), 24 Dec 2026. */
parse arg what rest
if what=='LOGIN' then do
  parse var rest senders users address password bridges
  list=.SmtpSenders~new(senders, .array~of('rasenfalcon.com'))
  logins=.SmtpSubmitLogins~new(list, users, bridges)
  say 'login' logins~bind(address, password)~ok 'wrong' logins~bind(address, password'x')~ok
  exit 0
end
parse var rest file ca address
v=.OpenSslSmimeMessageSignatureVerifier~new(ca)
s=.stream~new(file); s~open('read'); raw=s~charIn(1, s~chars); s~close
e=.SmtpEnvelope~new(address); e~addRecipient('postmaster@rasenfalcon.com')
r=v~inspect(.SmtpMessage~new(e, raw), address)
say 'mail present' r~value~present 'verified' r~value~verified 'signer' r~value~signerIdentity
::requires 'SmtpOpenSslSmimeVerifier.cls'
::requires 'SmtpSubmission.cls'
