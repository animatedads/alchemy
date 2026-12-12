/* Native ooDialog Database Lab: no browser, CSS or JavaScript.
 * Architecture: Tom Dyer. Code: ChatGPT (GPT-6).
 * CPL v1.0; uses the ordinary OodSurface kit from Designer v0.46.
 * Database truth and mutations come exclusively from OodDatabaseLab. */

::class OodDbGraphSurface public subclass OodSurfaceControl
::attribute model
::attribute listener
::attribute scroll
::attribute down
::attribute dragging
::method module_version class
  return "0.2"
::method module_lastChanged class
  return "2026-12-12"
::method module_version
  return "0.2"
::method module_lastChanged
  return "2026-12-12"
::method init unguarded
  use strict arg model
  forward class (super) arguments (.array~new) continue
  self~model = model; self~listener = .nil; self~scroll = 0
  self~down = .nil; self~dragging = .false
::method dimensions unguarded
  if self~link == .nil then return .array~of(570, 200)
  r = self~link~surface~clientRect
  return .array~of(r~right - r~left, r~bottom - r~top)
::method boxFor private unguarded
  use strict arg boxes, name
  do b over boxes
    if b["name"]~caselessEquals(name) then return b
  end
  return .nil

::method paint unguarded
  use strict arg gfx, width, height
  m = self~model
  white = .OodGfx~rgb(249, 251, 253)
  navy = .OodGfx~rgb(31, 60, 86)
  blue = .OodGfx~rgb(77, 124, 166)
  green = .OodGfx~rgb(50, 130, 94)
  grey = .OodGfx~rgb(105, 122, 140)
  gfx~fill(0, 0, width, height, white)
  boxes = m~layout(width)
  if boxes~items = 0 then do
    gfx~text(10, 14, "Create or open a database to see its tables", navy)
    return
  end
  -- Draw FK lines first, behind the table boxes. Full ON DELETE descriptions
  -- are projected in the dialog's native ListBox, not over the columns.
  i = 0
  do fk over m~links
    i += 1
    child = self~boxFor(boxes, fk[1])
    parent = self~boxFor(boxes, fk[3])
    if child == .nil | parent == .nil then iterate
    y1 = child["y"] + child["h"] / 2 - self~scroll
    y2 = parent["y"] + parent["h"] / 2 - self~scroll
    x1 = child["x"] + child["w"] / 2
    x2 = parent["x"] + parent["w"] / 2
    gfx~line(x1, y1, x2, y2, blue, 2)
    gfx~text((x1 + x2) / 2, (y1 + y2) / 2 - 10, "#" || i, blue, "BOLD")
  end
  do box over boxes
    x = box["x"]; y = box["y"] - self~scroll
    w = box["w"]; h = box["h"]
    if y + h < 0 | y > height then iterate
    if box["junction"] then do
      bg = .OodGfx~rgb(229, 248, 236); edge = green
    end
    else do
      bg = .OodGfx~rgb(255, 255, 255); edge = blue
    end
    gfx~box(x, y, w, h, bg, edge)
    table = m~table(box["name"])
    gfx~text(x + 6, y + 6, gfx~fitText(box["name"], w - 12, "BOLD"), navy, "BOLD")
    gfx~text(x + 6, y + 21, table["rows"] "rows", grey)
    k = 0
    do col over table["columns"]
      k += 1
      text = col[1] " " col[2]
      if col[4] == "1" then text ||= " PK"
      else if col[5] == "1" then text ||= " UNIQUE"
      gfx~text(x + 6, y + 31 + (k - 1) * 20, gfx~fitText(text, w - 12), navy)
    end
  end
  if self~dragging & self~down \== .nil then do
    a = self~down
    gfx~line(a[1], a[2], a[3], a[4], green, 2)
  end

::method notify private unguarded
  if self~listener \== .nil then self~listener~nativeGraphStatus(self~model~notice)
::method mouseDown unguarded
  use strict arg x, y, keys
  hit = self~model~hitAt(x, y, self~dimensions[1], self~scroll)
  self~down = .array~of(x, y, x, y)
  self~dragging = .false
  if hit == .nil then return
  if hit[1] == "TABLE" then do
    if self~listener \== .nil then self~listener~nativeGraphTable(hit[2])
    return
  end
  if self~model~source \== .nil then do
    self~model~finishLink(hit[2], hit[3])
    self~notify
    if self~listener \== .nil then self~listener~nativeGraphChanged
  end
  else do
    self~model~beginLink(hit[2], hit[3])
    self~notify
  end
  self~redraw
::method mouseMove unguarded
  use strict arg x, y, keys, down
  if self~down == .nil then return
  if \self~dragging then do
    if abs(x - self~down[1]) + abs(y - self~down[2]) < 6 then return
    if self~model~source == .nil then return
    self~dragging = .true
    if self~link \== .nil then self~link~capture
  end
  self~down[3] = x; self~down[4] = y
  self~redraw
::method mouseUp unguarded
  use strict arg x, y, keys
  if self~link \== .nil then self~link~release
  if self~dragging then do
    hit = self~model~hitAt(x, y, self~dimensions[1], self~scroll)
    if hit \== .nil then do
      if hit[1] == "COLUMN" then do
        self~model~finishLink(hit[2], hit[3])
        if self~listener \== .nil then self~listener~nativeGraphChanged
      end
      else self~model~cancelLink
    end
    else self~model~cancelLink
    self~notify
  end
  self~down = .nil; self~dragging = .false
  self~redraw
::method wheel unguarded
  use strict arg delta, keys
  width = self~dimensions[1]; height = self~dimensions[2]
  bottom = 0
  do b over self~model~layout(width)
    bottom = max(bottom, b["y"] + b["h"])
  end
  if delta > 0 then self~scroll = max(0, self~scroll - 40)
  else self~scroll = min(max(0, bottom - height + 14), self~scroll + 40)
  self~redraw
::method takeEscape unguarded
  if self~model~source == .nil then return .false
  self~model~cancelLink
  self~down = .nil; self~dragging = .false
  self~redraw
  self~notify
  return .true

/* The dialog contains native ListBoxes, Edits, CheckBoxes and OodSurface:
 * no inline HTML and no SQL text-entry field. */
::class OodDatabaseLabNativeDlg public subclass UserDialog inherit OodSurfaceHost
::attribute model get
::attribute lab get
::attribute graph get
::attribute nativeLayout get
::method module_version class
  return "0.2"
::method module_lastChanged class
  return "2026-12-12"
::method module_version
  return "0.2"
::method module_lastChanged
  return "2026-12-12"
::method init
  expose lab model graph dbNames tableNames nativeLayout
  use strict arg root
  forward class (super) arguments (.array~new) continue
  lab = .OodDatabaseLab~new(root)
  nativeLayout = .OodDbNativeLayout~new
  model = .OodDatabaseLabNativeModel~new(lab)
  graph = .OodDbGraphSurface~new(model)
  graph~listener = self
  dbNames = .array~new; tableNames = .array~new
  self~create(20, 20, 640, 460, "Database Lab - NoSQLServer", "CENTER THICKFRAME")
::method defineDialog
  self~createStaticText(-1, 6, 7, 58, 10, "", "Database")
  r = self~nativeLayout~rect(100)
  self~createEdit(100, r[1], r[2], r[3], r[4], "AUTOSCROLLH")
  r = self~nativeLayout~rect(102)
  self~createPushButton(102, r[1], r[2], r[3], r[4], "", "Create", "onCreateDB")
  r = self~nativeLayout~rect(101)
  self~createListBox(101, r[1], r[2], r[3], r[4], "NOTIFY VSCROLL")
  r = self~nativeLayout~rect(103)
  self~createPushButton(103, r[1], r[2], r[3], r[4], "", "Open selected", "onOpenDB")
  self~createStaticText(-1, 6, 49, 48, 10, "", "Table")
  r = self~nativeLayout~rect(110)
  self~createEdit(110, r[1], r[2], r[3], r[4], "AUTOSCROLLH")
  r = self~nativeLayout~rect(128)
  self~createPushButton(128, r[1], r[2], r[3], r[4], "", "Create", "onCreateTable")
  r = self~nativeLayout~rect(111)
  self~createListBox(111, r[1], r[2], r[3], r[4], "NOTIFY VSCROLL")
  r = self~nativeLayout~rect(112)
  self~createPushButton(112, r[1], r[2], r[3], r[4], "", "Edit selected", "onSelectTable")
  r = self~nativeLayout~rect(129)
  self~createPushButton(129, r[1], r[2], r[3], r[4], "", "Replace empty", "onReplaceTable")
  r = self~nativeLayout~rect(131)
  self~createPushButton(131, r[1], r[2], r[3], r[4], "", "Preview rows", "onPreview")
  r = self~nativeLayout~rect(120)
  self~createListBox(120, r[1], r[2], r[3], r[4], "NOTIFY VSCROLL")
  self~createStaticText(-1, 250, 111, 46, 10, "", "Column")
  r = self~nativeLayout~rect(121)
  self~createEdit(121, r[1], r[2], r[3], r[4], "AUTOSCROLLH")
  r = self~nativeLayout~rect(122)
  self~createListBox(122, r[1], r[2], r[3], r[4], "NOTIFY VSCROLL")
  r = self~nativeLayout~rect(123)
  self~createCheckBox(123, r[1], r[2], r[3], r[4], "", "Nullable")
  r = self~nativeLayout~rect(124)
  self~createCheckBox(124, r[1], r[2], r[3], r[4], "", "Primary")
  r = self~nativeLayout~rect(125)
  self~createCheckBox(125, r[1], r[2], r[3], r[4], "", "Unique")
  r = self~nativeLayout~rect(126)
  self~createPushButton(126, r[1], r[2], r[3], r[4], "", "Add column", "onAddColumn")
  r = self~nativeLayout~rect(127)
  self~createPushButton(127, r[1], r[2], r[3], r[4], "", "Remove column", "onRemoveColumn")
  r = self~nativeLayout~rect(132)
  self~createPushButton(132, r[1], r[2], r[3], r[4], "", "New table", "onNewTable")
  self~createStaticText(-1, 6, 228, 140, 10, "", "Database relationships")
  r = self~nativeLayout~rect(150)
  self~createListBox(150, r[1], r[2], r[3], r[4], "NOTIFY VSCROLL")
  r = self~nativeLayout~rect(160)
  self~defineSurface(160, r[1], r[2], r[3], r[4], "dbGraph", 161)
  r = self~nativeLayout~rect(165)
  self~createListBox(165, r[1], r[2], r[3], r[4], "VSCROLL")
  r = self~nativeLayout~rect(190)
  self~createStaticText(190, r[1], r[2], r[3], r[4], "", "Test-only storage; no SQL required")
  r = self~nativeLayout~rect(999)
  self~createPushButton(IDOK, r[1], r[2], r[3], r[4], "DEFAULT", "Close")
::method initDialog
  expose graph
  self~attachSurface(160, graph, 161)
  lb = self~newListBox(122)
  do type over .array~of("INTEGER", "TEXT", "VARCHAR", "DECIMAL", "BOOLEAN", "DATE", "DATETIME", "BLOB")
    lb~add(type)
  end
  lb~selectIndex(1)
  self~newCheckBox(123)~check
  actions = self~newListBox(150)
  do action over .array~of("RESTRICT", "CASCADE", "NO ACTION", "SET NULL")
    actions~add(action)
  end
  actions~selectIndex(1)
  self~connectListBoxEvent(150, "SELCHANGE", "onDeleteAction")
  self~connectListBoxEvent(111, "DBLCLK", "onSelectTable")
  self~fillDatabases
  self~fillTables
::method fillDatabases unguarded
  expose lab dbNames
  lb = self~newListBox(101)
  lb~deleteAll
  dbNames = .array~new
  do name over lab~databaseNames~makeArray("0a"x)
    if name == "" then iterate
    dbNames~append(name); lb~add(name)
  end
::method fillTables unguarded
  expose model tableNames
  model~refresh
  tableNames = .array~new
  lb = self~newListBox(111)
  lb~deleteAll
  do name over model~names
    tableNames~append(name); lb~add(name)
  end
  self~fillRelationships
  self~graph~redraw
::method fillRelationships unguarded
  expose model
  lb = self~newListBox(165)
  lb~deleteAll
  n = 0
  do fk over model~links
    n += 1
    lb~add("#" || n " " fk[1]"."fk[2] "->" fk[3]"."fk[4] " ON DELETE" fk[5])
  end
::method refreshColumns unguarded
  expose model
  lb = self~newListBox(120); lb~deleteAll
  do line over model~pending
    parse var line name "09"x type "09"x nullable "09"x primary "09"x unique
    label = name " " type
    if primary == "1" then label ||= " PK"
    if unique == "1" then label ||= " UNIQUE"
    lb~add(label)
  end
::method nativeGraphStatus unguarded
  use arg text
  self~newStatic(190)~setText(text)
::method nativeGraphChanged unguarded
  self~fillTables
::method nativeGraphTable unguarded
  use arg name
  self~newEdit(110)~setText(name)
  self~model~selectTable(name)
  self~refreshColumns
  self~nativeGraphStatus("Editing" name)
::method onCreateDB unguarded
  expose lab
  name = self~newEdit(100)~getText~strip
  signal on syntax name failed
  lab~createDatabase(name)
  self~fillDatabases
  self~fillTables
  self~nativeGraphStatus("Created database" name)
  return 0
failed:
  self~nativeGraphStatus(self~refusalText)
  return 0
::method onOpenDB unguarded
  expose lab dbNames
  i = self~newListBox(101)~selectedIndex
  if i < 1 | i > dbNames~items then return 0
  name = dbNames[i]
  signal on syntax name failed
  lab~openDatabase(name)
  self~fillTables
  self~nativeGraphStatus("Opened database" name)
  return 0
failed:
  self~nativeGraphStatus(self~refusalText)
  return 0
::method onSelectTable unguarded
  expose tableNames
  i = self~newListBox(111)~selectedIndex
  if i < 1 | i > tableNames~items then return 0
  self~nativeGraphTable(tableNames[i])
  return 0
::method onNewTable unguarded
  self~model~newTable
  self~newEdit(110)~setText("")
  self~refreshColumns
  self~nativeGraphStatus("New table definition")
  return 0
::method onAddColumn unguarded
  expose model
  name = self~newEdit(121)~getText~strip
  index = self~newListBox(122)~selectedIndex
  types = .array~of("INTEGER", "TEXT", "VARCHAR", "DECIMAL", "BOOLEAN", "DATE", "DATETIME", "BLOB")
  if index < 1 | index > types~items then index = 1
  nullable = self~newCheckBox(123)~checked
  primary = self~newCheckBox(124)~checked
  unique = self~newCheckBox(125)~checked
  ok = model~addColumn(name, types[index], nullable, primary, unique)
  self~refreshColumns
  if ok then do
    self~newEdit(121)~setText("")
    self~nativeGraphStatus("Column added")
  end
  else self~nativeGraphStatus(model~notice)
  return 0
::method onRemoveColumn unguarded
  i = self~newListBox(120)~selectedIndex
  if self~model~removeColumn(i) then self~refreshColumns
  return 0
::method saveTable unguarded
  use strict arg replace
  name = self~newEdit(110)~getText~strip
  if self~model~writeTable(name, replace) then self~fillTables
  self~nativeGraphStatus(self~model~notice)
  return 0
::method onCreateTable unguarded
  return self~saveTable(.false)
::method onReplaceTable unguarded
  return self~saveTable(.true)
::method onDeleteAction unguarded
  actions = .array~of("RESTRICT", "CASCADE", "NO ACTION", "SET NULL")
  i = self~newListBox(150)~selectedIndex
  if i >= 1 & i <= actions~items then self~model~onDelete = actions[i]
  return 0
::method onPreview unguarded
  name = self~newEdit(110)~getText~strip
  if name == "" then return 0
  signal on syntax name failed
  .OodDbPreviewDlg~new(name, self~lab~previewJSON(name))~execute("SHOWTOP")
  return 0
failed:
  self~nativeGraphStatus(self~refusalText)
  return 0
::method refusalText private unguarded
  c = condition("O")
  detail = c~at("ADDITIONAL")
  if detail \== .nil then do
    if detail~items > 0 then return detail[1]
  end
  return c~at("MESSAGE")
::method cancel unguarded
  if self~surfaceTookEscape then return 0
  forward class (super)

/* A read-only native preview. JSON is a transport projection from Alchemy,
 * not a SQL interpreter or browser-owned database. */
::class OodDbPreviewDlg public subclass UserDialog
::method module_version class
  return "0.2"
::method module_lastChanged class
  return "2026-12-12"
::method module_version
  return "0.2"
::method module_lastChanged
  return "2026-12-12"
::method init
  expose text
  use strict arg name, text
  forward class (super) arguments (.array~new) continue
  self~create(30, 30, 320, 220, "Preview - " || name, "CENTER")
::method defineDialog
  self~createEdit(101, 6, 6, 308, 184, "MULTILINE VSCROLL READONLY")
  self~createPushButton(IDOK, 252, 195, 62, 16, "DEFAULT", "Close")
::method initDialog
  expose text
  self~newEdit(101)~setText(text)

::requires "OodDatabaseLabNativeModel.cls"
::requires "OodSurface.cls"
::requires "OodSurfaceDlg.cls"
