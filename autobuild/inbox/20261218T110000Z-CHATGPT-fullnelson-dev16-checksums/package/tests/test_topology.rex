/* Full Nelson estate naming admission regression. Mirrors Grid~miNames
   dev17/dev18's MI-prefix contract, without simulating quorum or transport. */
checks=0; failures=0
call check 'reject legacy MI identifier', \validName('L1')
call check 'reject empty identifier', \validName('')
call check 'accept canonical MI identifier', validName('MI-L1')
do scenario over .array~of('split','failover')
  mus=.directory~new; mis=.directory~new; probes=.array~new
  s=.stream~new('grid/'scenario'.scn'); call check 'open' scenario,s~open('read')=='READY:'
  do while s~lines>0
    parse value s~linein with verb a b c d .
    select
      when verb=='MU' then mus[a]=b
      when verb=='MI' then do
        call check 'canonical name' scenario a,validName(a)
        call check 'unique MI' scenario a,\mis~hasIndex(a)
        call check 'known host MU' scenario a,mus~hasIndex(b)
        mis[a]=b
      end
      when verb=='AFTER' & b=='PROBE' then probes~append(d)
      otherwise nop
    end
  end
  s~close
  expected=4; if scenario=='split' then expected=5
  call check 'member count' scenario,mis~items==expected
  members=.directory~new
  do mi over mis~allIndexes
    if validName(mi) then members[mis[mi]]=1
  end
  call check 'voting MU count' scenario,members~items==expected
  call check 'one probe' scenario,probes~items==1
  do target over probes
    call check 'probe addresses declared US MI' scenario,mis~hasIndex(target) & mis[target]=='NYC'
  end
end
say checks-failures '/' checks 'TOPOLOGY CONTRACT PASS'
exit failures
validName: procedure
  use strict arg name
  return name~left(2)=='MI' & name~length>2
check: procedure expose checks failures
  use strict arg name,ok
  checks+=1
  if \ok then do; failures+=1; say 'FAIL' name; end
  return
