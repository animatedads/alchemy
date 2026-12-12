g=.CliUiTextGeometry
accent='c3a9'x
wide='e4b8ad'x
combining='cc81'x
emoji='f09f9880'x
call equal 1,g~width(accent),'Latin accent'
call equal 2,g~width(wide),'CJK width'
call equal 1,g~width('e'||combining),'combining width'
call equal 2,g~width(emoji),'emoji scalar width'
call equal accent,g~clip(accent||wide,2),'no partial wide glyph'
call equal ' ',g~slice(wide||'x',2,1),'wide left crop'
call equal 'e'||combining,g~clip('e'||combining||'X',1),'combining at edge'
call equal '?X',g~clip('ff'x||'X',2),'malformed safe text'
call equal ' X',g~clip('c29b'x||'X',2),'escaped C1 control'
call equal emoji,g~encode(128512),'four byte scalar'
call equal accent,g~encode(233),'two byte scalar'
call equal wide,g~encode(20013),'three byte scalar'
prompt=.CliUiPromptModel~new(wide||': ')
prompt~insert(accent||emoji)
call equal 7,prompt~caret,'byte offset retained'
prompt~backspace
call equal accent,prompt~buffer,'whole scalar backspace'
call equal 3,prompt~caret,'byte offset after deletion'
base=.CliUiHeadlessRenderer~new(6,8)
bound=.CliUiBoundedRenderer~new(base,6,8,2)
bound~drawText(2,7,wide||'X')
call equal 'default:'||wide,base~cell(2,7),'bounded right edge'
.CliUiPromptProjection~new(bound)~renderFooter(prompt,6,8)
call equal 6,base~cursor[2],'cell caret'
say 'PASS UTF-8 geometry, safe clipping, scalar encoding, prompt deletion and caret'
exit 0
equal: procedure
  use strict arg expected,actual,label
  if expected\==actual then raise syntax 93.900 array(label expected actual)
  return
::requires 'CliUiTextGeometry.cls'
::requires 'CliUiModels.cls'
::requires 'CliUiBoundedRenderer.cls'
::requires 'CliUiHeadlessRenderer.cls'
::requires 'CliUiProjection.cls'
