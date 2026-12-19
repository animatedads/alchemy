checks = 0
model = .TopicModel~new
model~readTopics('tests/topic-fixture/topics.txt')
model~readWordTopics('tests/topic-fixture/anchors.txt')
model~readTraining('tests/topic-fixture/training.txt')
session = model~session
paths = .array~of(path('wedding',0.10),path('army',0.12),path('combat',0.40))
neutral = .FFTopicBridge~rank(paths,session,0.05)
call ok neutral[1]['path']['text'] = 'wedding','unlocked preserves visual order'
call ok neutral[1]['reason'] = 'NO_LOCK','unlocked context disabled'
session~observe('army combat troops military')
call ok session~context('subject')~state = 'LOCKED','real topic lock'
before = session~evidence
ranked = .FFTopicBridge~rank(paths,session,0.05)
call ok ranked[1]['path']['text'] = 'army','context resolves close visual alternatives'
call ok ranked[1]['reason'] = 'LOCKED_CONTEXT','record context use'
call ok ranked[3]['reason'] = 'OUTSIDE_GEOMETRY_MARGIN','distant candidate remains visual'
call ok ranked[3]['wordScore'] == .nil,'no distant context score'
call ok session~evidence = before,'ranking does not train session'
call ok ranked[1]['path']['distance'] = 0.12,'retain visual score'
multi = .FFTopicBridge~rank(.array~of(path('army force',0.1)),session,1)
call ok multi[1]['reason'] = 'NOT_SINGLE_WORD','multiword stays visual'
call ok .FFTopicBridge~rank(.array~new,session,0)~items = 0,'empty paths'
say 'FIGURE FOUR TOPIC:' checks 'checks PASS'
exit 0
path: procedure
  use arg t,d
  p = .directory~new
  p['text'] = t
  p['distance'] = d
  return p
ok: procedure expose checks
  use arg test,label
  if \test then do
    say 'FAIL' label
    exit 1
  end
  checks += 1
  return
::requires 'FigureFourTopic.cls'
