dns=.SmtpMxDns~new
say "Default resolver:" dns~profile
if dns~profile="oosockets.network" then exit 0
if dns~profile="foreign.libresolv" then exit 3
exit 1
::requires "SmtpMxRouting.cls"
