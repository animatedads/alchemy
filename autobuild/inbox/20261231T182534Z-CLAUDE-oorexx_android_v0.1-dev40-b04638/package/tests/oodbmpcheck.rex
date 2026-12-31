/* oodbmpcheck.rex: ooDialog's native renderer (oodnative.cls): bitmap buttons.  The
   button's picture replaces its text, the disabled picture shows while it is disabled,
   and STRETCH fits it to the button.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
call writeBmp 'face.bmp', 'ff0000'x
call writeBmp 'off.bmp', '808080'x
passed = 0; failed = 0
dialog = .BmpCheck~new
dialog~create(10, 10, 180, 100, 'Bitmaps', 'CENTER')
ended = dialog~execute('SHOWTOP')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODBMPCHECK' passed 'passed,' failed 'failed'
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

::class BmpCheck subclass UserDialog
::attribute results
::method defineDialog
  self~results = .array~new
  self~createPushButton(100, 6, 6, 60, 30, '', 'One')
  self~createPushButton(101, 80, 6, 60, 30, '', 'Two')
  self~createToolBar(102, 0, 44, 180, 20)
  self~createListView(103, 6, 66, 60, 30, 'REPORT')
  self~createTreeView(104, 80, 66, 40, 30)
  self~createPushButton(IDOK, 124, 80, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~installBitmapButton(100, '', 'face.bmp', '', '', 'off.bmp')
  self~installBitmapButton(101, '', 'face.bmp', '', '', '', 'STRETCH')
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  one = top~control(100)~view
  two = top~control(101)~view
  self~note(one~text == '', 'the picture replaces the text')
  self~note(one~pictureName~word(1)~right(8) == 'face.bmp' & one~pictureName~word(2) == 'center', 'the first button shows its picture:' one~pictureName)
  self~note(two~pictureName~word(2) == 'fit', 'STRETCH fits it to the button:' two~pictureName)
  self~newPushButton(100)~disable
  call SysSleep 0.3
  self~note(one~pictureName~word(1)~right(7) == 'off.bmp', 'disabled, it shows the disabled picture:' one~pictureName)
  self~newPushButton(100)~enable
  call SysSleep 0.3
  self~note(one~pictureName~word(1)~right(8) == 'face.bmp', 'enabled again, the normal one:' one~pictureName)
  tb = self~newToolBar(102)
  list = .ImageList~create(.Size~new(2, 2), .Image~toID('ILC_COLOR24'), 2, 0)
  first = list~addMasked(.Image~getImage('face.bmp'), .Image~colorRef(255, 0, 255))
  second = list~add(.Image~getImage('off.bmp'))
  tb~setImageList(list)
  tb~addButtons(.array~of(.TbButton~new(301, '', '', 'ENABLED', 0, 0), .TbButton~new(302, '', '', 'ENABLED', 0, 1)))
  call SysSleep 0.5
  bar = top~control(102)
  made = bar~buttonViews
  self~note(made~items == 2, 'the bar has two buttons:' made~items)
  if made~items == 2 then do
    a = made[1][1]; b = made[2][1]
    self~note(a~text == '' & a~pictureName~word(1)~right(8) == 'face.bmp', 'the first shows the first picture:' a~pictureName)
    self~note(b~pictureName~word(1)~right(7) == 'off.bmp', 'the second the second:' b~pictureName)
  end
  lv = self~newListView(103)
  lv~insertColumnPX(0, 'Name', 120)
  lv~addRow(, 1, 'second picture')
  lv~addRow(, , 'no picture')
  lv~setImageList(list, 'SMALL')
  tree = self~newTreeView(104)
  tree~setImageList(list, 'NORMAL')
  root = tree~add('Root')
  item = tree~insert('TVI_ROOT', , 'Leaf', 0, 1)
  call SysSleep 0.8
  rowNames = top~control(103)~view~rowPictureNames
  self~note(rowNames~right(9) \== '' & rowNames~pos('off.bmp|') > 0 & rowNames~countStr('.bmp') == 1, 'the first list row has the second picture, the next none:' rowNames)
  treeNames = top~control(104)~view~rowPictureNames
  self~note(treeNames~countStr('face.bmp') == 1, 'the tree item made with a picture has it:' treeNames)
  tree~select(item)
  call SysSleep 0.8
  treeNames = top~control(104)~view~rowPictureNames
  self~note(treeNames~countStr('off.bmp') == 1, 'selected, it shows its selected picture:' treeNames)
  self~ok
  return
broke:
  c = condition('O'); say 'the driver failed:' c~code c~message 'at line' c~position
  self~note(.false, 'the driver ran to its end')
  self~ok
