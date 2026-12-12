/* Native span, actual Phonom dev1 control and explicit weighted-API fixture. */
parse arg model
if model=='' then exit 2
checks=0
p=.PhonomPredictor~new(model)
a=.SpearPhoneSpan~new(0,120,.array~of('T','UW'),.4,.true,.false)
b=.SpearPhoneSpan~new(0,120,.array~of('D','UW'),0,.true,.true)
pa=.SpearAlignedPath~new(a,'en-US-CMU')
pb=.SpearAlignedPath~new(b,'en-US-CMU')
r=pa~query(p,'en-US-CMU','there are')
call check r~candidates[1]['WORD']=='two','real Phonom contextual query'
call check pa~query(p,'en-US-CMU','i want')~candidates[1]['WORD']=='to','real Phonom homophone'
call check r~path==pa & r~path~span==a & r~acousticDelta=.4,'original native span and acoustic delta'
call check pb~query(p,'en-US-CMU','there are')~path~span==b,'competing path stays separate'
slots=pa~unitSlots
call check slots~items=2 & slots[1]~items=1 & slots[1]['T']=1 & slots[2]['UW']=1,'unit weights not derived from raw costs'
slots[1]['D']=1
call check pa~unitSlots[1]~items=1,'slot copies independent'
f=.WeightedFixture~new
accent=.AccentFixture~new('en-US-CMU',.false)
r=pa~queryWeighted(f,accent,'there are','89',5)
call check f~slots[1]['T']=1 & f~slots[1]~items=1 & f~slots[2]['UW']=1,'weighted API receives one exact path'
call check f~history=='there are' & f~keys=='89' & f~mode=='COMPLETE' & f~accent==accent,'weighted API forwards constraints and accent identity'
call check r~candidates[1]==f~candidate & r~path~span==a,'native candidate identity retained'
copy=r~candidates; copy~delete(1)
call check r~candidates~items=1,'defensive result collection'
e1=.EventFixture~new(0,50,'T',.4,.false,.true,.nil,.nil)
e2=.EventFixture~new(50,120,'UW',0,.true,.true,.object~new,0)
graph=.PathFixture~new(.array~of(e1,e2),.array~of(e2))
fromGraph=.SpearAlignedPath~fromGraphWord(graph,1,'en-US-CMU')
call check fromGraph~graphPath==graph & fromGraph~events[1]==e1 & fromGraph~events[2]==e2,'original timed event identities'
call check fromGraph~span~startMs=0 & fromGraph~span~endMs=120 & fromGraph~acousticDelta=.4,'complete interval and diagnostic cost'
call check fromGraph~query(p,'en-US-CMU','there are')~candidates[1]['WORD']=='two','graph word reaches actual Phonom'
call reject 'seam'
call reject 'silence'
call reject 'profile'
call reject 'accent'
call reject 'ambiguous'
call reject 'absent'
call reject 'alias'
call reject 'badindex'
call reject 'gap'
say checks 'checks passed (weighted API fixture only)'
exit 0
reject:
  use strict arg kind
  signal on syntax name caught
  select
    when kind=='seam' then x=.SpearAlignedPath~new(.SpearPhoneSpan~new(0,50,.array~of('T'),1,.false,.false),'en-US-CMU')
    when kind=='silence' then x=.SpearAlignedPath~new(.SpearPhoneSpan~new(0,50,.array~of('SIL'),0),'en-US-CMU')
    when kind=='profile' then x=pa~query(p,'en-GB-RP')
    when kind=='accent' then x=pa~queryWeighted(f,.AccentFixture~new('en-GB-RP',.false))
    when kind=='ambiguous' then x=pa~queryWeighted(f,.AccentFixture~new('en-US-CMU',.true))
    when kind=='absent' then x=pa~queryWeighted(f,.nil)
    when kind=='alias' then x=.SpearAlignedPath~new(.SpearPhoneSpan~new(0,50,.array~of('Q'),0),'en-GB-RP')
    when kind=='badindex' then x=.SpearAlignedPath~fromGraphWord(graph,2,'en-US-CMU')
    when kind=='gap' then do
      missing=.PathFixture~new(.array~of(e2),.array~of(e2))
      x=.SpearAlignedPath~fromGraphWord(missing,1,'en-US-CMU')
    end
    otherwise exit 2
  end
  signal off syntax
  say 'FAIL accepted' kind; exit 1
caught:
  signal off syntax
  call check 1,'rejected' kind
  return
check:
  use strict arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  checks+=1
  say 'PASS' label
  return
::requires 'lib/aligned_path.cls'
::requires 'PhonomPredictor.cls'
::class AccentFixture
::attribute modelProfile get
::method init
  expose modelProfile ambiguous
  use strict arg modelProfile,ambiguous
::method parentCodes
  expose ambiguous
  use strict arg token
  if ambiguous then return .array~of(token,'D')
  return .array~of(token)
::class WeightedFixture
::attribute slots get
::attribute history get
::attribute keys get
::attribute mode get
::attribute accent get
::attribute candidate get
::method predictWeightedAllophones
  expose slots history keys mode accent candidate
  use strict arg history,slots,keys,limit,mode,keyMode,accent
  candidate=.object~new
  return .array~of(candidate)
::class EventFixture
::attribute startMs get
::attribute endMs get
::attribute phone get
::attribute acousticDelta get
::attribute selected get
::attribute eligible get
::attribute observation get
::attribute wordStartMs get
::method init
  expose startMs endMs phone acousticDelta selected eligible observation wordStartMs
  use strict arg startMs,endMs,phone,acousticDelta,selected,eligible,observation,wordStartMs
::class PathFixture
::attribute events get
::attribute words get
::method init
  expose events words
  use strict arg events,words
