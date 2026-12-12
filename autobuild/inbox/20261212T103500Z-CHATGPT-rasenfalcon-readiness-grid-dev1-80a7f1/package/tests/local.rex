/* Architecture Tom Dyer; tests ChatGPT. Independent fixed expectations. */
use strict arg
s = .RasenFalconReadinessWitness~new
call equal s~state, '0'
call equal s~effects('ACTIVATE public_website'), 'NONE'
call equal s~handle('CHECK public_website', .nil), '1 public_website DESIGN_REQUIRES_PROOF 0/3 public.site-source public.owned-https public.live-probe'
call equal s~handle('CHECK private_office', .nil), '2 private_office DESIGN_REQUIRES_PROOF 0/3 private.https-auth private.ldap-active private.live-probe'
call equal s~handle('ACTIVATE public_website', .nil), '3 DENIED READ_ONLY'
call equal s~handle('CHECK mail', .nil), '4 mail DESIGN_REQUIRES_PROOF 0/5 mail.smtp mail.imap mail.ldap-rights mail.own-tls mail.live-probe'
call equal s~handle('CHECK internode', .nil), '5 internode DESIGN_REQUIRES_PROOF 0/4 internode.xtp-route internode.xtp-protection internode.named-service internode.deployment'
call equal s~handle('CHECK overall', .nil), '6 DESIGN_ONLY_NO_LIVE_ACTIVATION 0/4'
call equal s~handle('CHECK missing', .nil), '7 DENIED UNKNOWN_SERVICE'
call equal s~handle('CHECK public_website extra', .nil), '8 DENIED READ_ONLY'
restored = .RasenFalconReadinessWitness~new
restored~state = s~state
call equal restored~state, '8'
call equal restored~handle('CHECK overall', .nil), '9 DESIGN_ONLY_NO_LIVE_ACTIVATION 0/4'
call equal restored~state, '9'
say 'PASS 13/13 readiness witness'
exit 0

equal: procedure
  use strict arg actual, expected
  if actual \== expected then do
    say 'FAIL expected:' expected
    say 'FAIL actual:  ' actual
    exit 1
  end
  return
::requires 'RasenFalconReadinessWitness.cls'
