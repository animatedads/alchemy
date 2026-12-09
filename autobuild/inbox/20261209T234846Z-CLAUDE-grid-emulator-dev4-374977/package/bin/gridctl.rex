/* gridctl.rex PORT COMMAND... -- talk to an MU's control socket from outside the emulator.
   rexx gridctl.rex 7701 STATUS      rexx gridctl.rex 7701 KILL MI3      rexx gridctl.rex 7701 CUT MU-LON MU-MAN
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.  rexxos_grid_emulator v0.1-dev4. */
parse arg port cmd
if \datatype(port, "W") | cmd=="" then do; say "usage: rexx gridctl.rex PORT COMMAND"; exit 2; end
s=.Socket~new("AF_INET", "SOCK_STREAM", 0)
if s~connect(.InetAddress~new("127.0.0.1", port))<0 then do; say "cannot reach 127.0.0.1:"port; exit 1; end
ignore=s~send(cmd"0a"x)
out=""
do 200
  r=.array~of(s); w=.array~new; e=.array~new
  if s~select(r, w, e, 2)<1 then leave
  d=s~recv(65536); if d==.nil | d=="" then leave
  out=out||d
end
ignore=s~close
say out~strip("T", "0a"x)
exit 0
::requires "socket.cls"
