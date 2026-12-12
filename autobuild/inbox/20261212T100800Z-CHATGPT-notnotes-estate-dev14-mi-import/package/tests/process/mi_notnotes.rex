/* Trusted NotNotes Grid MI process entrypoint.
 * GridQf/Proxy supply one real Queue Fabric listener per MI, MU routing,
 * service discovery and heartbeat. This is the accepted Grid dev2 seam.
 * Native XTP per-client attestation and production LDAP remain out of scope.
 */
parse arg name mu loc inc dir muPort .
dir=dir~strip("B","'")
native=gridInstallCrypto()
if native \== "foreign.openssl.crypto" then do
  say "NATIVE_PROVIDER_REQUIRED" native
  exit 2
end
qf=.GridQf~new(name,dir,value("GRID_PSK",,"ENVIRONMENT"))
qf~site=loc
port=qf~listen(.Array~of(mu))
if port<=0 then exit 2
pf=dir||"/"||name||"."||inc||".port"
call lineout pf||".tmp",port
call lineout pf||".tmp"
call SysFileMove pf||".tmp",pf
proxy=.GridProxy~new(name,mu,qf,muPort,native,value("GRID_SEAL",,"ENVIRONMENT"))
proxy~beater
/* Grid publishes NOTNOTES.READ before starting these MI processes. */
do n=1 to 500
  ignore=proxy~recv(name)
  if proxy~resolve("NOTNOTES.READ")=="MI-NOTES" then leave
  call SysSleep 0.02
end
if proxy~resolve("NOTNOTES.READ")\=="MI-NOTES" then do
  say "FAIL named NotNotes service lookup"
  exit 3
end
work=value("NOTNOTES_FIXTURE_ROOT",,"ENVIRONMENT")
if work=="" then exit 4
if name=="MI-NOTES" then runFile=value("NOTNOTES_DEMO_ROOT",,"ENVIRONMENT")||"/tests/process/mi_provider.rex"
else runFile=value("NOTNOTES_DEMO_ROOT",,"ENVIRONMENT")||"/tests/process/mi_client.rex"
script=.Routine~newFile(runFile)
rc=script~call(name,proxy,work)
if rc\==0 then exit rc
call lineout work||"/"||name||".done","PASS"
call lineout work||"/"||name||".done"
do forever
  call SysSleep 3600
end
::requires "crypto.cls"
::requires "GridEmulator.cls"
