/* Real Foreign Runtime provider test. No mocked/fallback crypto accepted. */
n=0; failures=0
p=.NelsonEstateDigest~new
call check 'no installed provider',p~sha256('abc')==.nil
broker=.RuntimeImplementationBroker~new
installed=.CryptoForeignRuntimeInstaller~install(,broker)
h='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'
call check 'SHA256 abc',p~sha256('abc')~lower==h
call check 'SHA256 empty',p~sha256('')~lower=='e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
call check 'SHA256 binary',p~sha256('00ff0a'x)~lower=='712450d3c4a79eea9509e75dc1dacdeff58034df538536cfae2da882bd8a0c50'
s=.NelsonBoundScanner~new(p)
a=s~inspectPinned('abc',h,'object:1','policy:2','SCAN','route:3')
call check 'verified bound',a~status=='BOUND_LOCAL' & \a~permitted
call check 'same context',a~sameContext(h,'object:1','policy:2','SCAN','route:3')
call check 'stale policy',\a~sameContext(h,'object:1','policy:3','SCAN','route:3')
a=s~inspectPinned('abd',h,'object:1','policy:2','SCAN','route:3')
call check 'mutation',a~status=='DIGEST_MISMATCH' & a~assessment==.nil & \a~permitted
say n-failures '/' n 'ESTATE DIGEST PASS'
exit failures
check: procedure expose n failures
  use strict arg label,ok
  n+=1
  if \ok then do; failures+=1; say 'FAIL' label; end
  return
::requires 'NelsonBinding.cls'
::requires 'NelsonEstateDigest.cls'
::requires 'CryptoForeignRuntimeProvider.cls'
