checks = 0
s = .FFStroke~new(.array~of(.array~of(0,0),.array~of(2,0),.array~of(4,0),.array~of(4,4)),2)
simple = .FFPolylineFit~simplify(s,0)
call ok simple~points~items = 3,'remove collinear vertex'
call ok simple~width = 2,'preserve width'
coarse = .FFPolylineFit~simplify(s,10)
call ok coarse~points~items = 2,'large tolerance'
call ok coarse~points[1][1] = 0 & coarse~points[2][2] = 4,'preserve endpoints'
single = .FFStroke~new(.array~of(.array~of(1,1)),1)
call ok .FFPolylineFit~simplify(single,0)~points~items = 1,'point stroke'
repeat = .FFStroke~new(.array~of(.array~of(1,1),.array~of(1,1),.array~of(1,1)),1)
call ok .FFPolylineFit~simplify(repeat,0)~points~items = 2,'coincident endpoints'
g = .FFGlyph~new('A',0,1,.array~of(0,0,4,4),.array~of(s))
f = .FFPolylineFit~glyph(g,0)
call ok f~text = 'A' & f~strokes[1]~points~items = 3,'glyph fit'
idx = .FFReferenceIndex~new
idx~add('z',g,'fixture:z')
idx~add('a',f,'fixture:a')
call ok idx~size = 2,'reference count'
ranked = idx~rank(g)
call ok ranked~items = 2,'retain references'
call ok ranked[1]['id'] = 'a','deterministic ties'
call ok ranked[1]['provenance'] = 'fixture:a','retain provenance'
call ok fails('duplicate',idx,g),'reject duplicate'
call ok fails('negative',idx,g),'reject negative tolerance'
call ok fails('source',idx,g),'require provenance'
empty = .FFReferenceIndex~new
call ok empty~rank(g)~items = 0,'empty index'
isolated = .FFReferenceIndex~new
isolated~add('copy',g,'fixture:copy')
s~points[1][1] = 3
unchanged = isolated~rank(.FFGlyph~new('A',0,1,.array~of(0,0,4,4),.array~of(.FFStroke~new(.array~of(.array~of(0,0),.array~of(2,0),.array~of(4,0),.array~of(4,4)),2))))
call ok unchanged[1]['distance'] < 0.000001,'index snapshots source geometry'
say 'FIGURE FOUR LIBRARY:' checks 'checks PASS'
exit 0
ok: procedure expose checks
  use arg test,label
  if \test then do
    say 'FAIL' label
    exit 1
  end
  checks += 1
  return
fails: procedure
  use arg kind,idx,g
  signal on syntax name caught
  select
    when kind = 'duplicate' then idx~add('a',g,'fixture')
    when kind = 'negative' then x = .FFPolylineFit~simplify(g~strokes[1],-1)
    when kind = 'source' then idx~add('new',g,'')
  end
  return .false
caught:
  return .true
::requires 'FigureFourLibrary.cls'

