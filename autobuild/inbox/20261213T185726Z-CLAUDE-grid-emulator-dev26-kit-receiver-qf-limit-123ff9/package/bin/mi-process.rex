/* mi-process.rex NAME MU LOCATION INCARNATION DIR MU-PORT -- one MI emulator as its own OS process.
   Started by its MU (Grid~spawn).  It knows its MU only by name and the port of the MU's listener on this host,
   which stands for XTP Level 2 to its MU.  Its Queue Fabric key arrives in the environment (GRID_PSK), never on
   the command line.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.  rexxos_grid_emulator v0.1-dev8.
   dev6: each start-up step is written to this MI's log (stderr), so an MI that never reaches ALIVE says where it
   stopped (the Boston Crab chat saw MIs write their port file and then nothing). */
parse arg name mu loc inc dir muPort .
dir=dir~strip("B", "'")
parse version rexxVersion
call trace0 "MI process" name "of" mu "at" loc "incarnation" inc": starting, interpreter" rexxVersion
provider=gridInstallCrypto()
ignore=gridSerializeResolver()     /* dev8: an ooRexx defect, see GridResolver.cls */
call trace0 "crypto provider" provider
qf=.GridQf~new(name, dir, value("GRID_PSK",,"ENVIRONMENT")); qf~site=loc
port=qf~listen(.array~of(mu))
pf=dir"/"name"."inc".port"; call lineout pf".tmp", port; call lineout pf".tmp"
call SysFileMove pf".tmp", pf
call trace0 "listening on 127.0.0.1:"port"; MU" mu "listens on port" muPort
proxy=.GridProxy~new(name, mu, qf, muPort, provider, value("GRID_SEAL",,"ENVIRONMENT"))
proxy~beater
call trace0 "beater started; first message to the MU next (ALIVE)"
mi=.MiEmulator~new(name, mu, loc, inc, proxy, dir"/units/"name"/root."inc)
mi~start
call trace0 "MI started"
/* dev8: the MU ends this process; if the MU is gone for 30 s the proxy says so, and this MI ends itself. */
do until proxy~ended; call SysSleep 1; end
call trace0 "MU gone: this MI process ends"
qf~close
exit 3
trace0: procedure
  use arg text
  .error~lineout(time("L") "START" text)
  return
::requires "GridEmulator.cls"
