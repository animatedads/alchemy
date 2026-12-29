/* keeper.rex ROOT [MOST] - starts the networks that somebody asks for, each as a process of its own, sealed, and clears away what is over.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * ROOT/labs/ID/start is an order.  The keeper is the only part that starts a program.  It reads no request and opens no socket.  ROOT/keeper.stop ends it. */
parse arg root most .; if most == "" then most = 4; here = filespec("location", .context~package~name); call SysMkDir root; call SysMkDir root"/labs"; address system "chmod 711" root root"/labs"; call SysFileDelete root"/keeper.stop"
address system 'sh "'here'../bin/sealed.sh" true 2>/dev/null'; sealed = rc = 0; if \sealed then say "keeper: this system does not let me seal a process, so I start nothing"
call SysFileTree root"/labs/*", "OLD.", "DO"; do i = 1 to old.0; call clear old.i; end; say "keeper: ready, at most" most "networks"
told = 0
do forever
  now = .DateTime~new~fullDate / 1000000; if now - told > 5 then do; told = now; x = cageWrite(root"/keeper", now "sealed" sealed); end; if SysIsFile(root"/keeper.stop") then leave
  call SysFileTree root"/labs/*", "L.", "DO"; busy = 0; do i = 1 to l.0; if SysIsFile(l.i"/runs") then busy += 1; end
  do i = 1 to l.0
    f = l.i; if f~substr(f~lastPos("/") + 1)~verify("0123456789abcdef") > 0 then iterate
    if SysIsFile(f"/over") then do; call clear f; iterate; end
    if SysIsFile(f"/stop") & \SysIsFile(f"/runs") then do; call clear f; iterate; end
    if \SysIsFile(f"/start") then iterate
    minutes = cageRead(f"/start")~word(1); if \minutes~datatype("W") then minutes = 30; call SysFileDelete f"/start"
    if \sealed then do; x = cageWrite(f"/state.json", '{"state":"FAILED","why":"this computer does not let the network be sealed, and unsealed it does not run"}'); iterate; end
    if busy >= most then do; x = cageWrite(f"/state.json", '{"state":"FAILED","why":"all places are taken; stop another network first"}'); iterate; end
    x = cageWrite(f"/runs", ""); busy += 1; address system 'setsid sh "'here'cagerun.sh" "'f'" "'root'/keeper"' minutes '>/dev/null 2>&1 &'; say "keeper: a network starts"
  end
  call SysSleep 0.25
end
call SysFileTree root"/labs/*", "L.", "DO"; do i = 1 to l.0; x = cageWrite(l.i"/stop", ""); end; do 60; call SysFileTree root"/labs/*/runs", "R.", "FO"; left = 0; do i = 1 to l.0; if SysIsFile(l.i"/runs") & \SysIsFile(l.i"/over") then left += 1; end; if left = 0 then leave; call SysSleep 0.25; end
do i = 1 to l.0; call clear l.i; end; call SysFileDelete root"/keeper"; say "keeper: ended"; exit 0
clear: procedure expose root; parse arg f; if \f~abbrev(root"/labs/") | f~substr(f~lastPos("/") + 1)~verify("0123456789abcdef") > 0 then return; address system 'rm -rf -- "'f'"'; return
::requires "CageCore.cls"
::options digits 20
