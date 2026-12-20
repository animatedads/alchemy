dns=.SmtpMxDns~new
say "Default resolver:" dns~profile
if dns~profile<>"foreign.libresolv" then exit 1
dns~close
exit 0
::requires "SmtpMxRouting.cls"
