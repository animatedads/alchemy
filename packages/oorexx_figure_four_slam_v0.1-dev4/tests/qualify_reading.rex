checks = 0
a = candidate('a','A',0.1)
b = candidate('b','B',0.3)
c = candidate('c','é',0.05)
d = candidate('d','e',0.2)
r = .FFReading~assemble(.array~of(.array~of(a,b),.array~of(c,d)),3)
paths = r['paths']
call ok paths~items = 3,'bounded alternatives'
call ok r['pruned'],'reports pruning'
call ok paths[1]['text'] = 'Aé','best reading'
call ok paths[2]['text'] = 'Ae','second reading'
call ok paths[3]['text'] = 'Bé','third reading'
call ok paths[1]['evidence']~items = 2,'retain position evidence'
call ok paths[1]['evidence'][2]['id'] = 'c','retain identity'
call ok paths[1]['evidence'][2]['provenance'] = 'fixture:c','retain provenance'
empty = .FFReading~assemble(.array~new,2)
call ok empty['paths']~items = 1,'empty sequence has identity'
missing = .FFReading~assemble(.array~of(.array~of(a),.array~new),2)
call ok missing['paths']~items = 0,'empty position has no reading'
tie = .FFReading~assemble(.array~of(.array~of(candidate('x','X',1),candidate('y','Y',1))),2)
call ok tie['paths'][1]['text'] = 'X','stable ties'
call ok \tie['pruned'],'no false pruning'
call ok fails('width'),'reject width'
call ok fails('distance'),'reject negative distance'
call ok fails('unicode'),'reject malformed UTF-8'
idx = .FFReferenceIndex~new
stroke = .FFStroke~new(.array~of(.array~of(0,0),.array~of(4,4)),1)
glyph = .FFGlyph~new('A',0,1,.array~of(0,0,4,4),.array~of(stroke))
idx~add('ref',glyph,'fixture:ref')
fromIndex = .FFReading~assemble(.array~of(idx~rank(glyph)),1)
call ok fromIndex['paths'][1]['text'] = 'A','accept reference index output'
say 'FIGURE FOUR READING:' checks 'checks PASS'
exit 0
candidate: procedure
  use arg id,t,dist
  entry = .directory~new
  entry['id'] = id
  entry['text'] = t
  entry['distance'] = dist
  entry['provenance'] = 'fixture:' || id
  return entry
ok: procedure expose checks
  use arg test,label
  if \test then do
    say 'FAIL' label
    exit 1
  end
  checks += 1
  return
fails: procedure
  use arg kind
  signal on syntax name caught
  select
    when kind = 'width' then x = .FFReading~assemble(.array~new,0)
    when kind = 'distance' then x = .FFReading~assemble(.array~of(.array~of(candidate('x','X',-1))),1)
    when kind = 'unicode' then x = .FFReading~assemble(.array~of(.array~of(candidate('x','ff'x,1))),1)
  end
  return .false
caught:
  return .true
::requires 'FigureFourReading.cls'

