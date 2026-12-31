/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* nativeapp.rex: the shape of an application on .Android: tabs, a tree, a    */
/* table, a menu of its own in the three dots, and a menu that pops up.       */
.Android~clear                 -- nothing of a program before this one
app = .App~new
say 'The application is on the Native tab; its menu is in the three dots. Close ends it.'
.Android~pump
.Android~clear
return 0

::requires 'android.cls'

::class App
::method init
  expose tabs status table tree
  size = .Android~rootSize
  wide = .Android~toDp(size[1])
  high = .Android~toDp(size[2])
  status = .Android~view('label')
  status~place(12, 4, wide - 24, 28)
  status~text = 'Choose a tab.'
  tabs = .AndroidTabs~new
  tabs~place(0, 36, wide, high - 36)
  tabs~on('select', self, 'onTab')

  treePanel = tabs~add('Tree')
  tree = .AndroidTree~new(treePanel)
  tree~place(0, 0, wide, high - 80)
  estate = tree~add('Alchemy')
  tools = tree~add('Tools', estate)
  tree~add('Autobuild', tools)
  tree~add('Rasen Falcon', tools)
  rexx = tree~add('ooRexx', estate)
  tree~add('ooDialog', rexx)
  tree~add('ooRexx on Android', rexx)
  tree~add('Wire', estate)
  tree~on('select', self, 'onNode')

  tablePanel = tabs~add('Table')
  table = .Android~view('table', tablePanel)
  table~place(0, 0, wide, high - 140)
  table~columns(.array~of('Program', 'Kind', 'Where'), .array~of(140, 90, 130))
  rows = .array~new
  rows~append(.array~of('ooPaint', '.rxa', 'Dialogs tab'))
  rows~append(.array~of('Designer studio', '.rxa', 'Dialogs tab'))
  rows~append(.array~of('nativepaint', '.rex', 'Native tab'))
  rows~append(.array~of('nativekit', '.rex', 'Native tab'))
  rows~append(.array~of('console', '.rex', 'Console tab'))
  table~rows = rows
  table~on('select', self, 'onRow')
  more = .Android~view('button', tablePanel)
  more~text = 'Row menu'
  more~place(12, high - 134, 140, 48)
  more~on('click', self, 'onMore')

  aboutPanel = tabs~add('About')
  about = .Android~view('label', aboutPanel)
  about~place(16, 16, wide - 32, 200)
  about~text = 'ooRexx' .rexxinfo~version 'on' .Android~model || '0a'x || 'Tabs and the tree are Rexx classes built from native views.' || '0a'x || 'Architecture: Tom Dyer. Coding: Claude (Fable 5.2).'
  close = .Android~view('button', aboutPanel)
  close~text = 'Close'
  close~place(16, 230, 140, 48)
  close~on('click', self, 'onClose')

  .Android~menu(.array~of('About this program', 'Close the program'))
  .Android~onRoot('menu', self, 'onMenu')
::method onTab unguarded
  expose status
  use arg , index
  status~text = 'tab' index
::method onNode unguarded
  expose status
  use arg , node
  status~text = 'tree:' node~text '(level' node~level')'
::method onRow unguarded
  expose status
  use arg , extra
  status~text = 'table: row' extra
::method onMore unguarded
  expose status table
  use arg button
  chosen = .Android~popupMenu(.array~of('Open', 'Copy name', 'Remove'), button)
  status~text = 'row' table~selected': menu entry' chosen
::method onMenu unguarded
  expose tabs status
  use arg , extra
  parse var extra number title
  if number == 1 then do
    tabs~select(3)
    status~text = 'menu:' title
  end
  else .Android~stop
::method onClose unguarded
  .Android~stop
::method module_version
  return '0.1-dev26'
::method module_lastChanged
  return '2026-12-31'
