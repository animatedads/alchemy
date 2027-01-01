/* oodinnercheck.rex: ooDialog's native renderer (oodnative.cls): dialogs inside another
   dialog: the pages of a tab.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .InnerCheck~new
dialog~create(10, 10, 200, 160, 'Owner', 'CENTER')
ended = dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODINNERCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class InnerCheck subclass UserDialog
::attribute results unguarded
::attribute pages unguarded
::attribute heard unguarded
::method defineDialog
  self~results = .array~new
  self~createTab(100, 6, 6, 188, 120)
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  tab = self~newTab(100)
  tab~addSequence('First', 'Second')
  area = tab~windowRect
  tab~calcDisplayRect(area)
  self~screen2client(area)
  self~pages = .array~of(.InnerPage~new, .InnerPage~new)
  do page over self~pages
    page~ownerDialog = self
    page~create(0, 0, 180, 80)
    page~execute
    do while page~initializing
      call SysSleep 0.02
    end
    page~setWindowPos(tab~hwnd, area~left, area~top, 0, 0, 'NOSIZE')
  end
  self~pages[2]~hide
  self~start('drive')
::method ok unguarded
  do page over self~pages
    page~endExecution(.true)
  end
  return self~ok:super
::method onMenu unguarded
  use arg hwnd, x, y
  r = self~pages[2]~newListView(12)~windowRect
  self~heard = 'owner' (x >= r~left - 2 & x < r~right & y >= r~top - 2 & y < r~bottom)
  return .true
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  main = renderer~dialog(renderer~topDialog)
  self~note(main~control(100) \== .nil, 'the owner is still the top dialog')
  keys = renderer~keys
  self~note(keys~items == 3, 'three dialogs are open:' keys~items)
  one = renderer~dialog(keys[2]); two = renderer~dialog(keys[3])
  inside = .Android~ask('view.get', one~frame~id, 'rule.parent')
  self~note(inside == main~client~id, "a page is in the owner's client area:" inside main~client~id)
  self~note(one~shade == .nil & one~bar == 0, 'with no shade and no title')
  parse value main~control(100)~tabOp('rect', '', '', '') with l t r b
  self~note(abs(one~left - l) <= 2 & abs(one~top - t) <= 2, "it stands in the tab's room:" one~left one~top 'and' l t)
  self~note(one~shown & \two~shown, 'the first page shows, the second does not')
  r = self~pages[1]~newEdit(11)~windowRect
  me = self~windowRect
  self~note(r~left > me~left & r~top > me~top + main~bar, 'a control in it knows its place on the screen:' r~left r~top)
  at = .DlgUtil~windowFromPoint(.Point~new(r~left + 3, r~top + 3))
  self~note(at == self~pages[1]~newEdit(11)~hwnd, 'and is found there')
  before = one~left / main~fx
  renderer~rootResized
  self~note(abs(one~left / main~fx - before) < 0.1, 'a turn of the screen keeps it in its place:' one~left)
  self~pages[1]~ownMenu
  menu = .PopupMenu~new(300)
  menu~insertItem(1, 301, 'Owner', , , .true)
  menu~assignTo(self)
  menu~connectContextMenu("onMenu")
  self~heard = ''
  .Android~inject(one~control(12)~nativeView, 'long', 2); call SysSleep 0.5
  self~note(self~heard == 'page 1 1 1 1', 'a long press in a page opens the menu of the page, at the row pressed:' self~heard)
  self~pages[1]~hide; self~pages[2]~show
  self~heard = ''
  .Android~inject(two~control(12)~nativeView, 'long', 1); call SysSleep 0.5
  self~note(self~heard == 'owner 1', 'a page without a menu leaves it to its owner, at the same place:' self~heard)
  self~note(\one~shown & two~shown, 'the pages change')
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~ok

::class InnerPage subclass UserControlDialog
::method defineDialog
  self~createStaticText(-1, 6, 8, 30, 10, , 'City:')
  self~createEdit(11, 40, 6, 120, 12)
  self~createListView(12, 6, 24, 150, 50, 'REPORT')
::method initDialog
  list = self~newListView(12)
  list~insertColumn(0, 'Name', 60)
  list~addRow(, , 'one'); list~addRow(, , 'two')
/* a menu of this page's own, for its list */
::method ownMenu
  menu = .PopupMenu~new(400)
  menu~insertItem(1, 401, 'Page', , , .true)
  menu~assignTo(self)
  menu~connectContextMenu("onMenu", self~newListView(12)~hwnd)
::method onMenu unguarded
  use arg hwnd, x, y
  r = self~newListView(12)~windowRect
  self~ownerDialog~heard = 'page' (hwnd == self~newListView(12)~hwnd) (x >= r~left & x < r~right & y >= r~top & y < r~bottom) self~newListView(12)~selected self~rowAt(x, y)
  return .true
::method rowAt unguarded              -- what the program finds at the place it was told
  use strict arg x, y
  p = .Point~new(x, y)
  self~newListView(12)~screen2client(p)
  return self~newListView(12)~hitTestInfo(p)
