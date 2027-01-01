/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution. A copy is also available at https://www.oorexx.org/license.html */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 2026-12-31.           */
/*----------------------------------------------------------------------------*/
/* winnames.cls: Windows file names on a POSIX file system.
 *
 * Windows programs name files with "\" and without regard to case:
 *   ::requires "support\View.rex"   finds Support/View.rex
 *   "rc\CALCULATOR.RC"              finds rc/calculator.rc
 * On Android (and Linux) "support\View.rex" is one file name with a "\" in it.
 * This gives the interpreter that file: for every such name written in a
 * program of a directory tree, the file it means is copied once more under the
 * literal name, in each directory from which the name resolves the Windows way.
 * The programs stay unchanged.
 *
 * The rule is ooDialog/WASM's site/oodfiles.js (windowsNames, v0.2.0, by
 * Claude (Fable 5.2)), which does this for the WASM machine's file system
 * before a run; this is that rule in ooRexx for a real file system.
 *
 *   count = .WindowsNames~new(root)~apply      -- the number of names added
 */

::class WindowsNames public
::attribute root get
::attribute added get                  -- the names added, in the order they were made

::method init
  expose root files kids added
  use strict arg root
  root = root~strip("T", "/")
  files = .set~new                     -- every file of the tree, by its full name
  kids = .directory~new                -- directory -> table of lower-case name -> real name
  added = .array~new
  self~note(self~up(root), filespec("name", root))     -- ("..\Exercise07\Support\Model.rex" from inside Exercise07)
  call SysFileTree root"/*", "found.", "BOS"
  do i = 1 to found.0
    path = found.i
    if SysIsFile(path) then files~put(path)
    self~note(self~up(path), filespec("name", path))
  end

::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-31"

::method note
  expose kids
  use strict arg dir, name
  if \kids~hasIndex(dir) then kids[dir] = .directory~new
  kids[dir][name~lower] = name

::method up
  use strict arg path
  at = path~lastPos("/")
  if at <= 1 then return "/"
  return path~left(at - 1)

::method find
  expose kids
  use strict arg dir, name
  if \kids~hasIndex(dir) then return .nil
  return kids[dir][name~lower]

/* the real file a Windows name means from the directory base, or .nil */
::method resolve
  expose files
  use strict arg base, winName
  parts = winName~makeArray("\")
  dir = base
  count = parts~items
  position = 0
  do part over parts
    position = position + 1
    if part == "" | part == "." then iterate
    if part == ".." then do
      dir = self~up(dir)
      iterate
    end
    real = self~find(dir, part)
    if real == .nil then do
      if position == count then do
        real = self~find(dir, part".rex")
        if real == .nil then real = self~find(dir, part".cls")
      end
    end
    if real == .nil then return .nil
    dir = dir"/"real
  end
  if files~hasIndex(dir) then return dir
  return .nil

::method isProgram
  use strict arg path
  return "REX CLS RXO FRM ORX"~wordPos(path~substr(path~lastPos(".") + 1)~upper) > 0

/* the quoted names a program gives to ::requires or CALL */
::method requiredNames
  use strict arg text
  out = .array~new
  do line over text
    lower = line~lower
    do keyword over .array~of("::requires", "call")
      at = lower~pos(keyword)
      do while at > 0
        after = at + keyword~length
        before = lower~substr(max(at - 1, 1), 1)
        wholeWord = (keyword == "::requires")
        if \wholeWord then wholeWord = (at == 1 | \before~datatype("A") & before \== "_")
        rest = line~substr(after)
        if wholeWord & rest~left(1)~verify(" " || "09"x) == 0 & rest \== "" then do
          rest = rest~strip("L")
          quote = rest~left(1)
          if quote == '"' | quote == "'" then do
            closing = rest~pos(quote, 2)
            if closing > 2 then do
              name = rest~substr(2, closing - 2)
              if name~verify('"' || "'", "M") == 0 then out~append(name)
            end
          end
          else if keyword == "::requires" then out~append(rest~word(1)~upper)     -- (without quotes ooRexx reads it in capitals)
        end
        at = lower~pos(keyword, after)
      end
    end
  end
  return out

/* the quoted strings of a program that look like a file name: letters, digits,
   "_ . \ / -" and blanks, ending in a dot and one to five letters or digits */
::method literalNames
  use strict arg text
  out = .array~new
  allowed = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_ .\/-"
  do line over text
    at = line~verify('"' || "'", "M")
    do while at > 0
      quote = line~substr(at, 1)
      closing = line~pos(quote, at + 1)
      if closing == 0 then leave
      name = line~substr(at + 1, closing - at - 1)
      dot = name~lastPos(".")
      if name \== "" & name~verify(allowed) == 0 & dot > 1 then do
        extension = name~substr(dot + 1)
        if extension~length >= 1 & extension~length <= 5 & extension~datatype("A") then out~append(name)
      end
      at = line~verify('"' || "'", "M", closing + 1)
    end
  end
  return out

::method lines
  use strict arg path
  stream = .stream~new(path)
  if stream~open("read") \== "READY:" then return .array~new
  text = stream~arrayIn
  stream~close
  return text

/* a file under one more name; its place in the lists, so later names see it */
::method alias
  expose files added
  use strict arg real, alias
  if SysFileCopy(real, alias) \== 0 then return .false
  files~put(alias)
  added~append(alias)
  return .true

/* A file loaded under an added name sits, for the interpreter, in the directory
   of that name, not in its own.  What it requires by a plain name from its own
   directory must be found there too: follow those names as well. */
::method follow
  expose files
  use strict arg base, real
  if \self~isProgram(real) then return
  do name over self~requiredNames(self~lines(real))
    target = self~resolve(self~up(real), name)
    if target == .nil then target = self~resolve(base, name)
    alias = base"/"name
    if target == .nil then iterate
    if target == alias | files~hasIndex(alias) then iterate
    if self~alias(target, alias) then self~follow(base, target)
  end

::method apply
  expose root files added
  programs = .array~new
  do path over files~makeArray~sort
    if self~isProgram(path) then programs~append(path)
  end
  do path over programs
    text = self~lines(path)
    do winName over self~requiredNames(text)
      if winName~pos("\") == 0 then do               -- a plain name: the interpreter finds it, if its letters are right
        real = self~resolve(self~up(path), winName)
        alias = self~up(path)"/"winName
        if real \== .nil then if real \== alias & \files~hasIndex(alias) & filespec("name", real)~caselessEquals(winName) then self~alias(real, alias)
        iterate
      end
      base = self~up(path)                           -- the program's directory, then each one above it, up to the root
      do forever
        real = self~resolve(base, winName)
        alias = base"/"winName
        if real \== .nil then do
          if real \== alias & \files~hasIndex(alias) then do
            if self~alias(real, alias) then self~follow(base, real)
          end
        end
        if base == root | base == "/" then leave
        base = self~up(base)
      end
    end
  end
  -- Data files a program names in a string: "data\Items.txt", or "itemsI.inp" for ItemsI.INP
  do path over programs
    do written over self~literalNames(self~lines(path))
      real = self~resolve(self~up(path), written~changeStr("/", "\"))
      alias = self~up(path)"/"written
      if real == .nil then iterate
      if real == alias | files~hasIndex(alias) then iterate
      if alias~pos("/", self~up(path)~length + 2) > 0 then iterate     -- (written with "/": the directories exist under their own names or not at all)
      self~alias(real, alias)
    end
  end
  return added~items

/* addWindowsNames(directory): add the names; answers how many */
::routine addWindowsNames public
  use strict arg directory
  return .WindowsNames~new(directory)~apply
