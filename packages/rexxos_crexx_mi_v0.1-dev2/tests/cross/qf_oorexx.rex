/* qf_oorexx.rex MODE ... -- the ooRexx end of the cREXX link test: the grid emulator's own GridQf (GridProcess.cls,
   unchanged), as an MI process or MU uses it.  Key in GRID_PSK, routes in XTP_ROUTE_FILE.
   listen UNIT PEER DIR SECONDS   listen as GRID.UNIT trusting GRID.PEER; write DIR/UNIT.port; print each message
   send UNIT TOUNIT TOPORT DIR     send two VIEW-like messages to GRID.TOUNIT on TOPORT; print each result
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026. */
parse arg mode a1 a2 a3 a4 .
key=value("GRID_PSK",,"ENVIRONMENT")
say "ooRexx crypto provider:" gridInstallCrypto()
if mode=="listen" then do
  qf=.GridQf~new(a1, a3, key); qf~site="test"
  port=qf~listen(.array~of(a2))
  call lineout a3"/"a1".port", port; call lineout a3"/"a1".port"
  say "ooRexx GRID."a1 "listening on" port
  numeric digits 20; t0=time("T"); got=0
  do while time("T")-t0<a4 & got<3
    m=qf~recv
    if m==.nil then do; call SysSleep 0.1; iterate; end
    got+=1; line=""
    do k over m~allIndexes~sort
      v=m[k]
      if v~isA(.Directory) then v="DIR:"v~allIndexes~sort~makeString("L", ",")
      else if v~isA(.Array) then v="ARR:"v~makeString("L", ",")
      line=line k"="v
    end
    say "ooRexx got:"line
  end
  qf~close
  exit 0
end
qf=.GridQf~new(a1, a4, key); qf~site="test"
do i=1 to 2
  m=.directory~new; m["type"]="VIEW"; m["seq"]=i; m["alive"]="MI1=1 MI2=1"; m["svc"]="J1.P1=MI1@3"; m["from"]=a1
  n=.directory~new; n["x"]="1"; m["nested"]=n; m["list"]=.array~of("a", "b")
  say "ooRexx send" i":" qf~send(a2, a3, m) qf~lastError
end
exit 0
::requires "GridProcess.cls"
::requires "GridEmulator.cls"
