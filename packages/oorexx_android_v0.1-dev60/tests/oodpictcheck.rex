/* oodpictcheck.rex: ooDialog's native renderer (oodnative.cls): the pictures of buttons and
   tab titles, a picture behind a dialog, the program's own colours for the rows of a list-view
   and a tree-view, a control placed in another, a node found by its text.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
call writeBmp 'pict.bmp', 'ff0000'x
call writeBmp 'pictoff.bmp', '808080'x
dialog = .PictCheck~new
dialog~create(10, 10, 240, 200, 'Pictures', 'CENTER')
ended = dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK:' ended; end
say
say 'OODPICTCHECK' passed 'passed,' failed 'failed'
return failed

/* a 2x2 bitmap of one colour (24 bit; each row of 6 bytes is padded to 8) */
writeBmp: procedure
  use arg file, colour
  row = colour || colour || '0000'x
  head = 'BM' || le(54 + 16) || le(0) || le(54) || le(40) || le(2) || le(2) || '01001800'x || le(0) || le(16) || le(2835) || le(2835) || le(0) || le(0)
  stream = .stream~new(file)
  stream~open('write replace')
  stream~charOut(head || row || row)
  stream~close
  return
le: procedure
  return reverse(d2c(arg(1), 4))

::requires 'ooDialog.cls'

::class PictCheck subclass UserDialog inherit CustomDraw
::attribute results unguarded
::attribute asked unguarded
::method init
  forward class (super) continue
  self~CustomDraw
::method defineDialog
  self~results = .array~new
  self~asked = 0
  self~createPushButton(100, 6, 6, 60, 20, '', 'Words')
  self~createPushButton(101, 70, 6, 40, 20, '', '')
  self~createTab(102, 6, 30, 120, 30)
  self~createListView(103, 6, 64, 110, 60, 'REPORT')
  self~createTreeView(104, 120, 64, 100, 60, '')
  self~createEdit(105, 0, 0, 30, 12)
  self~createPushButton(IDOK, 60, 180, 40, 14, 'DEFAULT', 'OK')
  self~customDrawControl(103, 'ListView', onRow)
  self~customDrawControl(104, 'TreeView', onNode)
::method initDialog
  four = .ImageList~create(.Size~new(2, 2), 4, 4, 0)
  do name over .array~of('pict', 'pict', 'pict', 'pictoff')
    four~add(.Image~getImage(name'.bmp'))
  end
  self~newPushButton(100)~setImageList(four, .Rect~new(1, 1, 1, 1), 'TOP')
  one = .ImageList~create(.Size~new(2, 2), 4, 1, 0)
  one~add(.Image~getImage('pict.bmp'))
  self~newPushButton(101)~setImageList(one)
  tab = self~newTab(102)
  tab~setImageList(one)
  tab~insert(0, 'First', 0)
  tab~insert(1, 'Second')
  list = self~newListView(103)
  list~insertColumn(0, 'Name', 60)
  list~insertColumn(1, 'More', 40)
  list~addRow(, , 'one', 'a'); list~addRow(, , 'two', 'b')
  tree = self~newTreeView(104)
  tree~add('Root'); tree~add(, 'Leaf'); tree~add(, 'Last leaf')
  self~start('drive')
::method onRow unguarded
  use arg it
  self~asked = self~asked + 1
  if it~item \== 1 then return .false
  it~clrText = .Image~colorRef(255, 0, 0)
  it~clrTextBk = .Image~colorRef(0, 0, 255)
  return .true
::method onNode unguarded
  use arg it
  if it~level \== 1 then return .false
  it~clrText = .Image~colorRef(0, 128, 0)
  return .true
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 1.2
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  name = top~control(100)~nativeView~pictureName
  self~note(name~pos('pict.bmp') > 0 & name~word(name~words) == 'top', 'a button has its picture over its words:' name)
  name = top~control(101)~nativeView~pictureName
  self~note(name~pos('pict.bmp') > 0 & name~word(name~words) == 'center', 'one without words has it in the middle:' name)
  self~disableControl(100); call SysSleep 0.3
  name = top~control(100)~nativeView~pictureName
  self~note(name~pos('pictoff.bmp') > 0, 'disabled, its fourth picture:' name)
  first = top~control(102)~tabButton(1)~pictureName; second = top~control(102)~tabButton(2)~pictureName
  self~note(first~pos('pict.bmp') > 0 & second == '', 'the first title has a picture, the second none:' first second)
  said = .Android~ask('view.get', top~control(103)~nativeView~id, 'rule.colors')
  self~note(said == ';-1,#ff0000,#0000ff,', 'the second row has its colours:' said)
  call SysSleep 0.5
  self~note(self~asked == 2, 'each row is asked for once:' self~asked)
  tree = self~newTreeView(104)
  tree~expand(tree~root); call SysSleep 0.6
  said = .Android~ask('view.get', top~control(104)~nativeView~id, 'rule.colors')
  self~note(said == ';-1,#008000,,;-1,#008000,,', 'the nodes under the root have theirs:' said)
  found = tree~find('last', 0, .true)
  self~note(tree~itemText(found) == 'Last leaf' & tree~find('last', 0) == 0, 'a node is found by the start of its text')
  edit = self~newEdit(105)
  edit~setParent(self~newListView(103))
  edit~moveTo(.Point~new(5, 7)); call SysSleep 0.3
  a = top~control(105)~box; b = top~control(103)~box
  self~note(abs(a[1] - b[1] - 5) <= 1 & abs(a[2] - b[2] - 7) <= 1, 'a control is placed in another:' a[1] - b[1] a[2] - b[2])
  self~backgroundBitmap('pict.bmp', 'STRETCH'); call SysSleep 0.3
  name = top~client~pictureName
  self~note(name~pos('behindfit') > 0, 'a picture is behind the dialog:' name)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
