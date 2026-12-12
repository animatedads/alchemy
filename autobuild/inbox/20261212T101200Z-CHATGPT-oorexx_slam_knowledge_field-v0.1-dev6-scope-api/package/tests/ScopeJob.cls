/* The emulator uses the same gate; synthetic records only. */
::requires 'WikiRevisionGate.cls'
::class ScopeJob public
::method module_version class
  return '0.1-dev6'
::method module_lastChanged class
  return '2026-12-12'
::method init
  expose records rows gate
  use strict arg data, rows
  gate=.WikiRevisionGate~new(.ScopeJobFixtureDigest~new)
  records=.Array~new
  do line over data~makeArray('0a'x)
    line=line~strip
    if line \== '' then records~append(line)
  end
::method steps
  expose records rows
  return (records~items+rows-1)%rows
::method zero
  return '0 0'
::method add
  use strict arg a,b
  numeric digits 20
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2))
::method compute
  expose records rows gate
  numeric digits 20
  use strict arg k
  accepted=0
  excluded=0
  do i=(k-1)*rows+1 to min(k*rows,records~items)
    ns=records[i]
    select
      when ns == '0' then do
        decision=gate~classify(ns,'PRESENT','3','a9993e364706816aba3e25717850c26c9cd0d89d','abc')
        if decision \== 'VERIFIED_ORIGINAL' then raise syntax 93.900 array('Fixture main refusal')
        accepted+=1
      end
      when ns == '3' then do
        decision=gate~classify(ns,'PRESENT','5','','abc')
        if decision \== 'OUT_OF_SCOPE' then raise syntax 93.900 array('Fixture scope refusal')
        excluded+=1
      end
      otherwise raise syntax 93.900 array('Invalid scope fixture')
    end
  end
  return accepted excluded
::method report
  use strict arg counts
  return 'verified='word(counts,1) 'excluded='word(counts,2)
::class ScopeJobFixtureDigest
::method digestHex
  use strict arg data
  if data \== 'abc' then raise syntax 93.900 array('Unexpected fixture bytes')
  return 'a9993e364706816aba3e25717850c26c9cd0d89d'
