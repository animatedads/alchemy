/* Scalar editing with byte offsets, visible terminal cells and stale completion rejection. */
accent='c3a9'x
wide='e4b8ad'x
doc=.CliUiDocument~new('A'||accent||wide||'B'||'0a'x||'xy'||wide||'0a'x,'plain')
svc=.CliUiCompletionService~new
svc~register('plain',.TestProvider~new)
ed=.CliUiEditor~new(doc,.CliUiSimpleSyntax~new,svc,.CliUiViewport~new(4,8))
ctl=.CliUiEditorController~new(ed)
doc~setCaret(3)
call equal 2,doc~caret,'snap inside accent'
ctl~key('right')
call equal 4,doc~caret,'accent scalar'
call equal 3,doc~cellLocation[2],'cell column'
ctl~key('right',,.true)
range=doc~selection
call equal 4,range[1],'selection start'
call equal 7,range[2],'selection end'
ctl~key('text','Z')
call equal 'A'||accent||'ZB'||'0a'x||'xy'||wide||'0a'x,doc~text,'replace whole wide scalar'
doc~setCaret(4)
ctl~key('backspace')
call equal 'AZB'||'0a'x||'xy'||wide||'0a'x,doc~text,'delete whole accent'
doc~setCaret(2)
ctl~key('down')
call equal 2,doc~cellLocation[1],'vertical line'
call equal 2,doc~cellLocation[2],'vertical cell column'
ctl~key('end')
ctl~key('down')
call equal 3,doc~cellLocation[1],'trailing empty line'
call equal 1,doc~cellLocation[2],'empty line cell'
ctl~key('up')
call equal 5,doc~caret,'return to line start'
renderer=.CliUiHeadlessRenderer~new(4,8)
projection=.CliUiEditorProjection~new(ed,renderer)
doc~setCaret(10)
ed~ensureCaretVisible
projection~render
call equal 'default:xy'||wide,renderer~cell(2,1),'wide glyph projection'
call equal 5,renderer~cursor[2],'wide glyph caret'
ctl~resize(3,3)
renderer~resize(3,3)
projection~render
call equal 'default:'||wide,renderer~cell(2,1),'cell scroll'
call equal 3,renderer~cursor[2],'scroll caret'
ctl~resize(1,3)
renderer~resize(1,3)
projection~render
call equal .false,renderer~cursor[3],'status-only hides caret'
call equal .nil,renderer~cell(2,1),'no body overflow'
other=.CliUiDocument~new(accent,'plain')
otherEd=.CliUiEditor~new(other,.CliUiSimpleSyntax~new,svc,.CliUiViewport~new(3,8))
otherEd~requestCompletion
call equal .true,otherEd~acceptCompletion,'byte prefix accepted'
call equal 'ok',other~text,'replace prefix once'
otherEd~requestCompletion
other~insert('x')
call equal .false,otherEd~acceptCompletion,'stale completion refused'
call equal 'okx',other~text,'stale text unchanged'
empty=.CliUiDocument~new
empty~moveLine(1)
call equal 1,empty~caret,'empty document'
say 'PASS scalar editor movement, selection, cell projection and completion guards'
exit 0
equal: procedure
  use strict arg expected,actual,label
  if expected\==actual then raise syntax 93.900 array(label expected actual)
  return
::class TestProvider
::method complete
  use strict arg source,cursor,variables
  item=.CliUiCompletionItem~new('ok')
  item~prefixLength=2
  return .array~of(item)
::requires 'CliUiDocument.cls'
::requires 'CliUiEditor.cls'
::requires 'CliUiEditorController.cls'
::requires 'CliUiEditorProjection.cls'
::requires 'CliUiApplication.cls'
::requires 'CliUiCompletion.cls'
::requires 'CliUiSyntax.cls'
::requires 'CliUiHeadlessRenderer.cls'
