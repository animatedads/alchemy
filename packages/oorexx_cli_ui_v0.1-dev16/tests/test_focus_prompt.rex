/* Renderer-neutral focus viewport and scalar prompt history acceptance. */
form=.CliUiFormModel~new('Long form')
do i=1 to 120
  form~addField(.CliUiField~new('F'||i,'Field '||i,'Value '||i))
end
form~focus(120)
screen=.CliUiScreenModel~new('Focus')
screen~form=form
screen~status='READY'
screen~prompt=.CliUiPromptModel~new('> ')
renderer=.CliUiHeadlessRenderer~new(8,32)
projection=.CliUiScreenProjection~new(renderer)
projection~render(screen,8,32)
call equal 'selection:Field 120 : Value 120',renderer~cell(6,1),'focused field visible'
call equal 'status:READY',renderer~cell(7,1),'footer preserved'
call equal 'F120',form~focusedField~identity,'identity preserved'
form~moveFocus(-1)
projection~render(screen,8,32)
call equal 'selection:Field 119 : Value 119',renderer~cell(6,1),'previous field visible'
renderer~resize(7,32)
projection~render(screen,7,32)
call equal 'selection:Field 119 : Value 119',renderer~cell(5,1),'focus visible after resize'
call equal 'status:READY',renderer~cell(6,1),'resized footer preserved'
readonly=.CliUiFormModel~new('Read only')
readonly~addField(.CliUiField~new('R','Read only','Value',.false))
call equal 0,readonly~moveFocus(0),'zero movement terminates'
prompt=.CliUiPromptModel~new('> ')
prompt~insert('A'||'c3a9e4b8ad'x||'B')
call equal 8,prompt~caret,'byte offset'
call equal 4,prompt~moveCaret(-2),'left two scalars'
prompt~delete
call equal 'A'||'c3a9'x||'B',prompt~buffer,'delete wide scalar'
prompt~backspace
call equal 'AB',prompt~buffer,'backspace accent'
call equal 2,prompt~caret,'caret before B'
prompt~end
call equal 3,prompt~caret,'end'
prompt~home
call equal 1,prompt~caret,'home'
call equal 'AB',prompt~submit,'first command'
prompt~insert('second')
call equal 'second',prompt~submit,'second command'
prompt~insert('draft')
prompt~moveCaret(-2)
call equal 'second',prompt~historyPrevious,'recall newest'
prompt~insert(' edited')
call equal 'AB',prompt~historyPrevious,'recall older'
call equal 'AB',prompt~historyPrevious,'history lower bound'
call equal 'second',prompt~historyNext,'history not mutated'
call equal 'draft',prompt~historyNext,'restore draft'
call equal 4,prompt~caret,'restore draft caret'
call equal 'draft',prompt~historyNext,'history upper bound'
prompt~cancel
call equal '',prompt~buffer,'cancel'
call equal 'second',prompt~historyPrevious,'cancel resets navigation'
say 'PASS bounded form focus, resize, UTF-8 prompt movement and draft history'
exit 0
equal: procedure
  use strict arg expected,actual,label
  if expected\==actual then raise syntax 93.900 array(label expected actual)
  return
::requires 'CliUiForm.cls'
::requires 'CliUiModels.cls'
::requires 'CliUiScreen.cls'
::requires 'CliUiHeadlessRenderer.cls'
