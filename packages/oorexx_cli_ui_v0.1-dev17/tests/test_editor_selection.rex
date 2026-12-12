/* Visible selection runs and revision-bound completion. */
accent='c3a9'x; wide='e4b8ad'x
doc=.CliUiDocument~new('A'||accent||wide||'B'||'0a'x||'xy','plain')
svc=.CliUiCompletionService~new
svc~register('plain',.CliUiWordCompletion~new(.array~of('abc','abd')))
ed=.CliUiEditor~new(doc,.CliUiSimpleSyntax~new,svc,.CliUiViewport~new(4,8))
r=.CliUiHeadlessRenderer~new(4,8)
p=.CliUiEditorProjection~new(ed,r)
doc~setCaret(2)
doc~setCaret(7,.true)
ed~ensureCaretVisible
p~render
call equal 'default:A',r~cell(1,1),'unselected prefix'
call equal 'selection:'||accent||wide,r~cell(1,2),'selected scalars'
call equal 'default:B',r~cell(1,5),'unselected suffix'
ed~resize(4,3)
r~resize(4,3)
ed~ensureCaretVisible
p~render
call equal 'selection:'||wide,r~cell(1,1),'horizontal clip selected glyph'
call equal 'default:B',r~cell(1,3),'horizontal suffix'
doc~setCaret(2)
doc~setCaret(10,.true)
ed~resize(4,8)
r~resize(4,8)
ed~viewport~left=1
ed~ensureCaretVisible
p~render
call equal 'selection:'||accent||wide||'B',r~cell(1,2),'multiline selection first line'
call equal 'selection:x',r~cell(2,1),'multiline selection second line'
call equal 'default:y',r~cell(2,2),'multiline suffix'
doc~setCaret(10)
p~render
call equal 'default:xy',r~cell(2,1),'selection cleared'
call equal .nil,r~cell(2,2),'old styled run removed'
other=.CliUiDocument~new('ab','plain')
otherEd=.CliUiEditor~new(other,.CliUiSimpleSyntax~new,svc,.CliUiViewport~new(4,8))
otherEd~requestCompletion
revision=other~revision
other~insert('x')
other~backspace
call equal 'ab',other~text,'restored original text'
call equal revision+2,other~revision,'monotonic document revision'
call equal .false,otherEd~acceptCompletion,'reverted text invalidates old candidate'
otherEd~requestCompletion
call equal .true,otherEd~acceptCompletion,'fresh completion accepted'
call equal 'abc',other~text,'fresh replacement'
say 'PASS editor visible selection runs, horizontal and multiline clipping, revision-bound completion'
exit 0
equal: procedure
  use strict arg expected,actual,label
  if expected\==actual then raise syntax 93.900 array(label expected actual)
  return
::requires 'CliUiDocument.cls'
::requires 'CliUiEditor.cls'
::requires 'CliUiEditorProjection.cls'
::requires 'CliUiApplication.cls'
::requires 'CliUiCompletion.cls'
::requires 'CliUiSyntax.cls'
::requires 'CliUiHeadlessRenderer.cls'
