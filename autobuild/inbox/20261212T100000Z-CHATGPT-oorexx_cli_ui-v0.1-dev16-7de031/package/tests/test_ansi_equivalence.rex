parse arg mode rows cols scenario
if mode='ansi' then renderer=.CliUiAnsiRenderer~new(0,1,rows,cols)
else renderer=.CliUiHeadlessRenderer~new(rows,cols)
table=.CliUiTableModel~new(.array~of('Key','Status'))
do i=1 to 5
  table~append('PR-'||i,.array~of('PR-'||i,'PENDING'))
end
table~select(1)
screen=.CliUiScreenModel~new('Mini NotNotes')
screen~navigation=.array~of('Documents','Views','Approval Queue')
screen~table=table
screen~status='Ready'
screen~prompt=.CliUiPromptModel~new('Command: ')
screen~prompt~insert('a'~copies(cols+10))
if scenario='unicode' then do
  screen~title='Documents '||'e4b8ad'x||' '||'c3a9'x
  screen~prompt~insert('65cc81e4b8adf09f9880'x)
end
form=.CliUiFormModel~new('Request')
form~addField(.CliUiField~new('name','Name','Engineering'))
form~addField(.CliUiSelectionField~new('status','Status','Pending',.array~of(.CliUiChoice~new('P','Pending'),.CliUiChoice~new('A','Approved')),'P'))
screen~form=form
map=.CliUiActionMap~new
map~bind('DOWN','NEXT')~bind('ENTER','OPEN')~bind('A','APPROVE')~bind('Q','RETURN')
trace=.array~new
keys=.array~of('DOWN','ENTER','A','Q')
if scenario='unicode' then do
  map~bind('c3a9'x,'APPROVE')
  keys[3]='c3a9'x
end
do i=1 to keys~items
  trace~append(applyAction(screen,table,map,nextChord(mode,renderer,keys[i])))
end
projection=.CliUiScreenProjection~new(renderer)
projection~render(screen,rows,cols)
if mode='ansi' then renderer~close
else do
  do r=1 to rows
    cell=renderer~cell(r,1)
    if cell==.nil then iterate
    say 'CELL|'||r||'|'||cell~substr(cell~pos(':')+1)
  end
  point=renderer~cursor
  say 'CURSOR|'||point[1]||'|'||point[2]
end
do entry over trace
  say 'TRACE|'||entry
end
say 'PASS frame'
::routine applyAction
  use strict arg screen,table,map,chord
  action=map~resolve(chord)
  if action==.nil then raise syntax 93.900 array('Unknown action' chord)
  select
    when action='NEXT' then table~move(1)
    when action='OPEN' then do
      detail=.CliUiDetailModel~new(table~selectedIdentity)
      detail~addField('Status','PENDING')
      detail~addSection('Dependencies','SUP-1 APPROVED'||'0a'x||'More text'~copies(10))
      screen~detail=detail
    end
    when action='APPROVE' then do
      row=table~row(table~selected)
      row[2][2]='APPROVED'
      screen~detail~fields[1][2]='APPROVED'
    end
    when action='RETURN' then screen~status='Returned '||table~selectedIdentity
  end
  return action||':'||table~selectedIdentity

::routine nextChord
  use strict arg mode,renderer,expected
  if mode<>'ansi' then return expected
  key=renderer~pollKey(1000)
  if key==.nil then raise syntax 93.900 array('Missing ANSI key')
  chord=key[1]
  if chord='TEXT' then chord=renderer~keyText(key)~upper
  return chord

::requires 'CliUiTable.cls'
::requires 'CliUiForm.cls'
::requires 'CliUiModels.cls'
::requires 'CliUiScreen.cls'
::requires 'CliUiHeadlessRenderer.cls'
::requires 'CliUiAnsiRenderer.cls'
