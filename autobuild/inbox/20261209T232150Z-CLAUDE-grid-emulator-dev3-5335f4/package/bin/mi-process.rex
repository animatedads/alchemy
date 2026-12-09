/* mi-process.rex NAME MU LOCATION INCARNATION DIR MU-PORT -- one MI emulator as its own OS process.
   Started by its MU (Grid~spawn).  It knows its MU only by name and the port of the MU's listener on this host,
   which stands for XTP Level 2 to its MU.  Its Queue Fabric key arrives in the environment (GRID_PSK), never on
   the command line.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.  rexxos_grid_emulator v0.1-dev3. */
parse arg name mu loc inc dir muPort .
dir=dir~strip("B", "'")
provider=gridInstallCrypto()
qf=.GridQf~new(name, dir, value("GRID_PSK",,"ENVIRONMENT")); qf~site=loc
port=qf~listen(.array~of(mu))
pf=dir"/"name"."inc".port"; call lineout pf".tmp", port; call lineout pf".tmp"
call SysFileMove pf".tmp", pf
proxy=.GridProxy~new(name, mu, qf, muPort, provider, value("GRID_SEAL",,"ENVIRONMENT"))
proxy~beater
mi=.MiEmulator~new(name, mu, loc, inc, proxy, dir"/units/"name"/root."inc)
mi~start
do forever; call SysSleep 3600; end     /* an EXIT here would end the MI's threads too; the MU ends this process */
::requires "GridEmulator.cls"
