/* Synthetic geometry only. */
checks = 0
call ok .FFUnicode~scalars('A£é')~items = 3,'UTF-8 scalar count'
call ok .FFUnicode~slice('A£é',1,2) = '£é','scalar slicing'
box = .array~of(0,0,10,10)
line = .FFStroke~new(.array~of(.array~of(1,1),.array~of(9,9)),1)
other = .FFStroke~new(.array~of(.array~of(1,9),.array~of(9,1)),1)
a = .FFGlyph~new('A',0,1,box,.array~of(line))
b = .FFGlyph~new('B',0,1,box,.array~of(other))
crop = .FFCrop~new('synthetic',10,10,'A',.array~of(a),'fixture')
call ok crop~glyphs~items = 1,'crop holds glyph'
same = .FFGeometry~compare(a,a)
different = .FFGeometry~compare(a,b)
call ok same['distance'] < 0.000001,'identical geometry'
call ok different['distance'] > 0.1,'distinct geometry'
r = .FFGeometry~rank(a,.array~of(b,a))
call ok r[1]['text'] = 'A','rank closest'
call ok r[2]['text'] = 'B','preserve alternative'
shift = .FFStroke~new(.array~of(.array~of(2,2),.array~of(18,18)),2)
scaled = .FFGlyph~new('A',0,1,.array~of(0,0,20,20),.array~of(shift))
call ok .FFGeometry~compare(a,scaled)['distance'] < 0.000001,'scale normalization'
call ok \line~validateBounds(5,5),'reject out of bounds'
call ok \a~validateCrop('B',10,10),'reject wrong text'
call ok \a~validateCrop('A',5,5),'reject clipped glyph'
lig = .FFGlyph~new('é',0,1,box,.array~of(line))
call ok lig~validateCrop('é',10,10),'multibyte glyph'
call ok rejected('utf8'),'reject overlong UTF-8'
call ok rejected('surrogate'),'reject surrogate UTF-8'
call ok rejected('truncated'),'reject truncated UTF-8'
call ok rejected('width'),'reject nonpositive pen width'
call ok rejected('span'),'reject invalid scalar span'
call ok rejected('crop'),'reject mismatched transcription'
call ok rejected('empty'),'reject empty stroke'
call ok rejected('geometry'),'reject missing geometry'
multi = .FFGlyph~new('é',1,1,box,.array~of(line))
call ok multi~validateCrop('Aé',10,10),'scalar offsets after ASCII'
tie = .FFGeometry~rank(a,.array~of(a,a))
call ok tie~items = 2,'retain equal alternatives'
say 'FIGURE FOUR:' checks 'checks PASS'
exit 0
ok: procedure expose checks
  use arg condition,label
  if \condition then do
    say 'FAIL' label
    exit 1
  end
  checks += 1
  return
rejected: procedure expose a
  use arg kind
  signal on syntax name caught
  select
    when kind = 'utf8' then tmp = .FFUnicode~scalars('c0af'x)
    when kind = 'surrogate' then tmp = .FFUnicode~scalars('eda080'x)
    when kind = 'truncated' then tmp = .FFUnicode~scalars('e282'x)
    when kind = 'width' then tmp = .FFStroke~new(.array~of(.array~of(1,1)),0)
    when kind = 'span' then tmp = .FFUnicode~slice('a',1,1)
    when kind = 'crop' then tmp = .FFCrop~new('x',10,10,'B',.array~of(a),'test')
    when kind = 'empty' then tmp = .FFStroke~new(.array~new,1)
    when kind = 'geometry' then tmp = .FFGeometry~directed(.array~new,.array~new)
    otherwise return .false
  end
  return .false
caught:
  return .true
::requires 'FigureFour.cls'

