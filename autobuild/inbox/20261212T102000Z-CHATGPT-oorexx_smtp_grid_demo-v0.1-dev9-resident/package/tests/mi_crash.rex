/* Same trusted commissioning seam as emulator dev2 bin/mi-process.rex.
 * This role-specific service entrypoint is an additive qualification adapter,
 * not a new emulator. GridQf/Proxy retain control plane; XTP carries mail
 * reference and replies directly between two real MI processes.
 */
parse arg name mu loc inc dir muPort .
dir=dir~strip("B","'")
provider=gridInstallCrypto()
if provider<>"foreign.openssl.crypto" then exit 2
qf=.GridQf~new(name,dir,value("GRID_PSK",,"ENVIRONMENT")); qf~site=loc
port=qf~listen(.array~of(mu))
if port<=0 then exit 2
pf=dir||"/"||name||"."||inc||".port"
call lineout pf||".tmp",port; call lineout pf||".tmp"
call SysFileMove pf||".tmp",pf
proxy=.GridProxy~new(name,mu,qf,muPort,provider,value("GRID_SEAL",,"ENVIRONMENT"))
/* The existing MI transport runs only control-plane traffic. */
proxy~beater
demo=value("DEMO_ROOT",,"ENVIRONMENT")
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
if name=="MI-SMTP" then file=demo||"/tests/crash_mail_server.rex"
else file=demo||"/tests/crash_mail_client.rex"
r=.Routine~newFile(file)
code=r~call(name mu loc inc)
if code<>0 then exit code
call lineout work||"/"||name||".done","PASS"; call lineout work||"/"||name||".done"
do forever; call SysSleep 3600; end
::requires "GridEmulator.cls"
