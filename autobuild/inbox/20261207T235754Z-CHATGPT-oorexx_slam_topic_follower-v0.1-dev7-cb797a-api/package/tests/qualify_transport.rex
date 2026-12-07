parse arg root
r = .Reader~new(root)
m = .GraphTopicModel~new(root,r~cs)
checks = 0
fails = 0
/* Authored qualification fixture, not the user transcript and not a
   natural-corpus accuracy benchmark. Lock each independent topic. */
cases = .array~of(,
 .array~of('logistics','logistics supply line refueling'),,
 .array~of('animal-transport','horse-drawn cart draft animal pack animal'),,
 .array~of('armoured-vehicles','armored vehicle tank tank destroyer armour'),,
 .array~of('aviation','aircraft airplane aviation jet'),,
 .array~of('manufacturing','factory assembly line manufacturing mass production'),,
 .array~of('firearms','rifle pistol carbine machine gun'),,
 .array~of('rocketry','rocket rocket engine rocket propulsion'),,
 .array~of('air-warfare','bomber fighter aircraft air raid bombing'),,
 .array~of('submersibles','submarine submersible U-boat'))
do pair over cases
  s = m~session
  a = s~observeCaption('',pair[2])
  node = m~nodes[pair[1]]
  call check s~snapshot[node]~state == 'LOCKED',pair[1] 'independent lock, support' s~snapshot[node]~support
end
s = m~session
a = s~observeCaption('','U-boat')
call check a~items == 1,'hyphenated compound is one observation'
call check a[1]~string == 'U-boat' & a[1]~offset == 1,'exact original surface and offset'
call check a[1]~concept == r~cs~concept('oewn:86795475-n'),'canonical U-boat concept'
call check s~observed == 2 & s~matched == 2,'word counters exclude internal punctuation'
a = s~observeCaption('','U - boat')
call check a~items == 3,'spaced dash remains hard boundary'
a = s~observeCaption('','U, boat')
call check a~items == 3,'comma remains hard boundary'
short = m~session
wide = m~session(160)
call check short~localWindow == 48 & wide~localWindow == 160,'explicit independent window'
do s over .array~of(short,wide)
  s~observeCaption('','rifle pistol carbine machine gun')
end
n = m~nodes['firearms']
call check short~snapshot[n]~state == 'LOCKED' & wide~snapshot[n]~state == 'LOCKED','both acquire same evidence'
unknown = ''
do i=1 to 65; unknown = unknown 'qzx' || i; end
short~observeCaption('',unknown)
wide~observeCaption('',unknown)
call check short~snapshot[n]~state == 'TRACKING','short window expires'
call check wide~snapshot[n]~state == 'LOCKED','wide window holds same source cues'
call check short~snapshot(.true)[n]~state == 'LOCKED','document remains independently locked'
unknown = ''
do i=1 to 120; unknown = unknown 'zqx' || i; end
wide~observeCaption('',unknown)
call check wide~snapshot[n]~state == 'TRACKING','wide window expires'
call check wide~snapshot(.true)[n]~state == 'LOCKED','cumulative independent of window'
call check rejects(m,0),'zero window rejected'
call check rejects(m,10001),'unbounded window rejected'
call check rejects(m,'abc'),'nonnumeric window rejected'
say 'TRANSPORT_PROFILE_CHECKS' checks 'FAILED' fails
exit (fails > 0)
check:
  use strict arg ok,msg
  checks += 1
  if \ok then do
    say 'FAIL:' msg
    fails += 1
  end
  return
rejects: procedure
  use strict arg m,n
  signal on syntax name denied
  s = m~session(n)
  return .false
denied:
  return .true
::requires 'GraphTopicFollower.cls'
::requires 'reader.cls'
