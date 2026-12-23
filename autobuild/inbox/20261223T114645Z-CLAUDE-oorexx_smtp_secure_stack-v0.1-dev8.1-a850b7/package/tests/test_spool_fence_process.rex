parse arg mode root ready
fence=.SmtpLocalSpoolFence~new(root,"bridge")
r=fence~acquire
if mode="busy" then do
  if r~code="DISPATCH_FENCE_BUSY" then do; say "PASS competing process denied"; exit 0; end
  say "FAIL" r~code; exit 1
end
if \r~ok then do; say "FAIL" r~code; exit 1; end
if mode="hold" then do
  call lineout ready,"ready"; call lineout ready
  do forever
    call SysSleep 1
  end
end
if \r~value~release then exit 1
fence~close
say "PASS process death returned kernel fence"
exit 0
::requires "SmtpLocalSpoolFence.cls"
