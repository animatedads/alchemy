/* Trusted fixture entrypoint, same processMode seam as accepted SMTP grid demo.
   No shell, no job-side failover, real GridQf and GridProxy control plane. */
parse arg name mu loc inc dir muPort .
dir=dir~strip("B","'")
provider=gridInstallCrypto()
if provider<>"foreign.openssl.crypto" then exit 2
qf=.GridQf~new(name,dir,value("GRID_PSK",,"ENVIRONMENT")); qf~site=loc
port=qf~listen(.array~of(mu))
if port<=0 then exit 2
pf=dir||"/"||name||"."||inc||".port"
call lineout pf||".tmp",port; call stream pf||".tmp","c","close"
call SysFileMove pf||".tmp",pf
proxy=.GridProxy~new(name,mu,qf,muPort,provider,value("GRID_SEAL",,"ENVIRONMENT"))
proxy~beater
work=value("IMAP_GRID_WORK",,"ENVIRONMENT")
root=value("IMAP_GRID_FIXTURE",,"ENVIRONMENT")
if loc~upper~left(2)<>"UK" then exit 2
config=work||"/"||name||".env"
s=.stream~new(config); s~open("read")
do while s~lines>0
  parse value s~linein with key "=" val
  if wordpos(key,"IMAP_IMAPS_TEST_PORT IMAP_TEST_CERT IMAP_TEST_KEY IMAP_TEST_READY IMAP_TEST_STORE IMAP_TEST_WRITABLE CLUSTER_BOOTSTRAP CLUSTER_PHASE CLUSTER_ARM CLUSTER_MARK")=0 then exit 2
  call value key,val,"ENVIRONMENT"
end
s~close
say "IMAPS_MI_ENTRY" name mu loc inc
r=.Routine~newFile(root||"/tests/with_crypto_provider.rex")
code=r~call(root||"/tests/cluster_fixture.rex")
exit code
::requires "GridEmulator.cls"
