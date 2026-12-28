/* Demo fake USS. Architecture: Tom Dyer. Code: Muse. */
fs=.UssFs~new; link=.UssLink~new(fs); sh=.UssShell~new(fs,link)
do cmd over .array~of("pwd","ls -l /etc","cat /etc/motd","mkdir proj","cd proj","echo hello > a.txt","echo world >> a.txt","cat a.txt","grep world a.txt","wc a.txt","ls -l")
  say "$" cmd; out=sh~exec(cmd); if out\="" then say out
end
say; say "--- link flap (fibre pulled) ---"; link~flap; say sh~exec("ls")
say "--- heal ---"; link~heal; say sh~exec("ls")
svc=.UssService~new(fs)
say; say svc~render("json","list","/etc")
say svc~render("xml","list","/etc")
::requires "Uss.cls"
