/* ooDialog Database Lab native controller: no toolkit and no SQL synthesis.
 * Architecture: Tom Dyer. Code: ChatGPT (GPT-6).
 * Licence: CPL 1.0, same terms as ooDialog and native OodStudio.
 * All DDL and FK validation is delegated to OodDatabaseLab/NoSQLServer. */
::class OodDatabaseLabNativeModel public
::attribute lab get
::attribute tables get
::attribute names get
::attribute links get
::attribute source get
::attribute notice get
::attribute pending get
::attribute selectedTable get
::attribute onDelete
::method module_version class
  return "0.2"
::method module_lastChanged class
  return "2026-12-12"
::method module_version
  return "0.2"
::method module_lastChanged
  return "2026-12-12"

::method init
  expose lab tables names links source notice pending selectedTable onDelete
  use strict arg lab
  tables = .directory~new; names = .array~new; links = .array~new
  source = .nil; notice = ""; pending = .array~new; selectedTable = ""
  onDelete = "RESTRICT"
  self~refresh

/* The catalogue, not SQL or JavaScript, is the only graph authority. */
::method refresh
  expose lab tables names links
  tables = .directory~new; names = .array~new; links = .array~new
  if lab~name == "" then return .true
  do line over lab~graphLines~makeArray("0a"x)
    f = line~makeArray("09"x)
    select
      when f[1] == "TABLE" & f~items >= 3 then do
        t = .directory~new
        t["name"] = f[2]; t["rows"] = f[3]
        t["columns"] = .array~new; t["fks"] = .array~new
        tables[f[2]~upper] = t
        names~append(f[2])
      end
      when f[1] == "COLUMN" & f~items >= 7 then do
        t = tables[f[2]~upper]
        if t \== .nil then t["columns"]~append(.array~of(f[3], f[4], f[5], f[6], f[7]))
      end
      when f[1] == "FK" & f~items >= 6 then do
        t = tables[f[2]~upper]
        if t \== .nil then do
          fk = .array~of(f[2], f[3], f[4], f[5], f[6])
          t["fks"]~append(fk); links~append(fk)
        end
      end
      otherwise nop
    end
  end
  names~sort
  return .true

::method table
  expose tables
  use strict arg name
  return tables[name~upper]
::method column
  use strict arg tableName, columnName
  t = self~table(tableName)
  if t == .nil then return .nil
  do c over t["columns"]
    if c[1]~caselessEquals(columnName) then return c
  end
  return .nil
::method isKey
  use strict arg tableName, columnName
  c = self~column(tableName, columnName)
  if c == .nil then return .false
  return c[4] == "1" | c[5] == "1"
::method junction
  use strict arg name
  t = self~table(name)
  if t == .nil then return .false
  if t["fks"]~items \= 2 then return .false
  parent1 = t["fks"][1]; parent2 = t["fks"][2]
  if parent1[3]~caselessEquals(parent2[3]) then return .false
  extras = 0
  do c over t["columns"]
    isForeign = .false
    do fk over t["fks"]
      if fk[2]~caselessEquals(c[1]) then isForeign = .true
    end
    if \isForeign then do
      extras += 1
      if c[4] \= "1" then return .false
    end
  end
  return extras <= 1

/* Deterministic, viewport-sized rectangles in pixels; graph surface scrolls. */
::method layout
  use strict arg width = 570
  out = .array~new; count = 0; y = 8; rowHeight = 0
  wide = max(145, trunc(width * .34))
  do name over self~names
    if self~junction(name) then iterate
    t = self~table(name)
    h = 32 + 20 * t["columns"]~items
    col = count // 2
    if col = 0 then do
      y += rowHeight; rowHeight = 0
    end
    x = 12
    if col = 1 then x = width - wide - 12
    b = .directory~new
    b["name"] = name; b["x"] = x; b["y"] = y
    b["w"] = wide; b["h"] = h; b["junction"] = .false
    out~append(b)
    rowHeight = max(rowHeight, h + 50); count += 1
  end
  j = 0
  do name over self~names
    if \self~junction(name) then iterate
    t = self~table(name)
    h = 42 + 20 * t["columns"]~items
    total = 0; parents = 0
    do fk over t["fks"]
      do b over out
        if b["name"]~caselessEquals(fk[3]) then do
          total += b["y"] + b["h"] / 2; parents += 1
        end
      end
    end
    top = y + rowHeight + j * (h + 20)
    if parents > 0 then top = max(12, trunc(total / parents) - h / 2 + j * (h + 20))
    b = .directory~new
    b["name"] = name; b["x"] = trunc((width - 112) / 2)
    b["y"] = top; b["w"] = 112; b["h"] = h; b["junction"] = .true
    out~append(b); j += 1
  end
  return out

::method hitAt
  use strict arg x, y, width = 570, scroll = 0
  y += scroll
  do b over self~layout(width)
    if x < b["x"] | x > b["x"] + b["w"] then iterate
    if y < b["y"] | y > b["y"] + b["h"] then iterate
    if y < b["y"] + 27 then return .array~of("TABLE", b["name"])
    index = trunc((y - b["y"] - 31) / 20) + 1
    t = self~table(b["name"])
    if index >= 1 & index <= t["columns"]~items then do
      c = t["columns"][index]
      return .array~of("COLUMN", b["name"], c[1], self~isKey(b["name"], c[1]))
    end
    return .array~of("TABLE", b["name"])
  end
  return .nil

::method beginLink
  expose source notice
  use strict arg tableName, columnName
  if \self~isKey(tableName, columnName) then do
    notice = "Start from a PRIMARY KEY or UNIQUE column"
    return .false
  end
  source = .array~of(tableName, columnName)
  notice = "Choose target for" tableName"."columnName
  return .true
::method cancelLink
  expose source notice
  source = .nil; notice = ""
  return .true
::method finishLink
  expose source notice lab onDelete
  use strict arg childTable, childColumn
  if source == .nil then return .false
  parent = source
  source = .nil; notice = ""
  signal on syntax name refused
  result = lab~addRelationship(parent[1], parent[2], childTable, childColumn, onDelete)
  signal off syntax
  if result \= "SUCCESS" then do
    notice = "Relationship was not created"
    return .false
  end
  self~refresh
  notice = parent[1]"."parent[2] "->" childTable"."childColumn
  return .true
refused:
  c = condition("O")
  detail = c~at("ADDITIONAL")
  if detail \== .nil then do
    if detail~items > 0 then notice = detail[1]
  end
  if notice == "" then notice = c~at("MESSAGE")
  return .false

::method addColumn
  expose pending notice
  use strict arg name, type = "TEXT", nullable = "1", primary = "0", unique = "0"
  if name~strip == "" then do
    notice = "Enter a column name"
    return .false
  end
  if primary == "1" then nullable = "0"
  pending~append(name~strip || "09"x || type~upper || "09"x || nullable || "09"x || primary || "09"x || unique)
  notice = ""
  return .true
::method removeColumn
  expose pending
  use strict arg index
  if index < 1 | index > pending~items then return .false
  next = .array~new
  do i = 1 to pending~items
    if i \= index then next~append(pending[i])
  end
  pending = next
  return .true
::method newTable
  expose pending selectedTable
  pending = .array~new; selectedTable = ""
  return .true
::method selectTable
  expose lab pending selectedTable
  use strict arg name
  pending = .array~new
  do line over lab~schema(name)~makeArray("0a"x)
    if line \== "" then pending~append(line)
  end
  selectedTable = name
  return pending~items
::method writeTable
  expose lab pending notice selectedTable
  use strict arg name, replace = .false
  if pending~items = 0 then do
    notice = "Add one or more columns"
    return .false
  end
  notice = ""
  signal on syntax name failed
  spec = pending~makeString("L", "0a"x)
  if replace then result = lab~replaceEmptyTable(name, spec)
  else result = lab~createTable(name, spec)
  signal off syntax
  if result \= "SUCCESS" then do
    notice = "Table was not written"
    return .false
  end
  selectedTable = name
  self~refresh
  notice = "Table" name "saved"
  return .true
failed:
  c = condition("O")
  detail = c~at("ADDITIONAL")
  if detail \== .nil then do
    if detail~items > 0 then notice = detail[1]
  end
  if notice == "" then notice = c~at("MESSAGE")
  return .false


/* Native DLU geometry is modeled in ooRexx, not CSS. */
::class OodDbNativeLayout public
::attribute boxes get
::method module_version class
  return "0.2"
::method module_lastChanged class
  return "2026-12-12"
::method module_version
  return "0.2"
::method module_lastChanged
  return "2026-12-12"
::method init
  expose boxes
  boxes = .directory~new
  boxes["100"] = .array~of(60, 5, 130, 13)
  boxes["101"] = .array~of(250, 5, 175, 35)
  boxes["102"] = .array~of(192, 5, 52, 14)
  boxes["103"] = .array~of(434, 5, 102, 14)
  boxes["110"] = .array~of(60, 46, 130, 13)
  boxes["111"] = .array~of(250, 46, 175, 54)
  boxes["112"] = .array~of(434, 46, 102, 14)
  boxes["120"] = .array~of(6, 128, 216, 65)
  boxes["121"] = .array~of(250, 125, 128, 13)
  boxes["122"] = .array~of(385, 125, 110, 65)
  boxes["123"] = .array~of(504, 125, 90, 11)
  boxes["124"] = .array~of(504, 143, 90, 11)
  boxes["125"] = .array~of(504, 161, 90, 11)
  boxes["126"] = .array~of(250, 161, 62, 14)
  boxes["127"] = .array~of(314, 161, 65, 14)
  boxes["128"] = .array~of(192, 46, 52, 14)
  boxes["129"] = .array~of(192, 66, 52, 14)
  boxes["131"] = .array~of(434, 66, 102, 14)
  boxes["132"] = .array~of(250, 181, 129, 14)
  boxes["150"] = .array~of(480, 209, 120, 38)
  boxes["160"] = .array~of(6, 250, 624, 135)
  boxes["165"] = .array~of(6, 392, 624, 32)
  boxes["190"] = .array~of(6, 430, 510, 20)
  boxes["999"] = .array~of(540, 430, 90, 16)
::method rect
  use strict arg id
  return self~boxes[id~string]
::method overlapCount
  expose boxes
  ids = boxes~allIndexes
  overlaps = 0
  do i = 1 to ids~items
    a = boxes[ids[i]]
    do j = i + 1 to ids~items
      b = boxes[ids[j]]
      if a[1] < b[1] + b[3] & a[1] + a[3] > b[1] & -
         a[2] < b[2] + b[4] & a[2] + a[4] > b[2] then overlaps += 1
    end
  end
  return overlaps

::requires "OodDatabaseLab.cls"
