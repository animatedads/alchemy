/* Contract tests use a fixture digest table, NOT a crypto implementation. */
n=0; failures=0
h='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'
s=.NelsonBoundScanner~new(.FixtureDigest~new)
a=s~inspectPinned('abc',h,'object:1','policy:2','SCAN','route:3')
call check 'bound',a~status=='BOUND_LOCAL'
call check 'actual digest',a~digest==h
call check 'scan result',a~assessment~evidenceStatus=='NO_CANDIDATE'
call check 'no release',\a~permitted & \a~assessment~permitted
call check 'same binding',a~sameContext(h,'object:1','policy:2','SCAN','route:3')
call check 'digest case',a~sameContext(h~upper,'object:1','policy:2','SCAN','route:3')
call check 'changed source',\a~sameContext(h,'object:2','policy:2','SCAN','route:3')
call check 'changed policy',\a~sameContext(h,'object:1','policy:3','SCAN','route:3')
call check 'changed operation',\a~sameContext(h,'object:1','policy:2','COPY','route:3')
call check 'changed route',\a~sameContext(h,'object:1','policy:2','SCAN','route:4')
call check 'changed digest',\a~sameContext('0'~copies(64),'object:1','policy:2','SCAN','route:3')
call check 'invalid context',\a~sameContext(h,'object:1','policy:2','SCAN',.nil)
a=s~inspectPinned('hello',h,'object:1','policy:2','SCAN','route:3')
call check 'mutation rejected',a~status=='DIGEST_MISMATCH' & a~assessment==.nil & \a~permitted
call check 'mismatch no provenance',a~digest=='' & a~sourceRevision==''
call check 'mismatch not reusable',\a~sameContext(h,'object:1','policy:2','SCAN','route:3')
a=s~inspectPinned('abc','wrong','object:1','policy:2','SCAN','route:3')
call check 'bad hash',a~status=='INVALID_DIGEST'
a=s~inspectPinned('abc',h,'object:1','','SCAN','route:3')
call check 'missing policy',a~status=='INVALID_CONTEXT'
a=s~inspectPinned('abc',h,'object:1','policy:2','SCAN','a b')
call check 'unsafe ID',a~status=='INVALID_CONTEXT'
a=s~inspectPinned('abc',h,'object:1','policy:2','SCAN','r'~copies(129))
call check 'long ID',a~status=='INVALID_CONTEXT'
a=s~inspectPinned(.nil,h,'object:1','policy:2','SCAN','route:3')
call check 'invalid input',a~status=='INVALID_INPUT'
a=s~inspectPinned('a'~copies(262145),h,'object:1','policy:2','SCAN','route:3')
call check 'byte bound',a~status=='BYTE_LIMIT'
a=.NelsonBoundScanner~new(.nil)~inspectPinned('abc',h,'object:1','policy:2','SCAN','route:3')
call check 'provider absent',a~status=='DIGEST_UNAVAILABLE'
a=s~inspectPinned('unavailable',h,'object:1','policy:2','SCAN','route:3')
call check 'provider nil',a~status=='DIGEST_UNAVAILABLE'
a=s~inspectPinned('throws',h,'object:1','policy:2','SCAN','route:3')
call check 'provider failure closed',a~status=='INSPECTION_UNAVAILABLE' & \a~permitted
say n-failures '/' n 'BINDING PASS'
exit failures
check: procedure expose n failures
  use strict arg label,ok
  n+=1
  if \ok then do; failures+=1; say 'FAIL' label; end
  return
::class FixtureDigest
::method sha256
  use strict arg bytes
  select
    when bytes=='abc' then return 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'
    when bytes=='hello' then return '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824'
    when bytes=='throws' then raise syntax 93.900 array('fixture failure')
    otherwise return .nil
  end
::requires 'NelsonBinding.cls'
