/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution. A copy is also available at https://www.oorexx.org/license.html */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 2026-12-31.           */
/*----------------------------------------------------------------------------*/
/* rxa.cls: the manifest of an .rxa application (RXA.md, format version 1).
 *
 *   manifest = .RxaManifest~fromFile(path)       -- or ~new(arrayOfLines)
 *   manifest~problems                            -- an array of what is wrong; empty when it is good
 *   manifest~name  ~main  ~version  ~arguments  ~wantsWindowsNames  ~needs  ~value("Author")
 */
::class RxaManifest public
::method fromFile class
  use strict arg path
  stream = .stream~new(path)
  if stream~open("read") \== "READY:" then return self~new(.array~new)
  text = stream~arrayIn
  stream~close
  return self~new(text)

::method init
  expose values
  use strict arg text
  values = .directory~new
  do line over text
    line = line~strip~strip("T", "0d"x)
    if line == "" | line~left(1) == "#" then iterate
    colon = line~pos(":")
    if colon < 2 then iterate
    values[line~left(colon - 1)~strip~upper] = line~substr(colon + 1)~strip
  end

::method value
  expose values
  use strict arg key
  found = values[key~upper]
  if found == .nil then return ""
  return found

::method name;         return self~value("Name")
::method main;         return self~value("Main")
::method version;      return self~value("Version")
::method arguments;    return self~value("Arguments")
::method needs;        return self~value("Needs")
::method wantsWindowsNames; return self~value("Windows-Names")~lower == "yes"

/* what is wrong with it, for a person; an empty array when nothing is */
::method problems
  out = .array~new
  if self~value("Rxa-Version") \== "1" then out~append("Rxa-Version is not 1 (it is '"self~value("Rxa-Version")"')")
  name = self~name
  if name == "" then out~append("Name is missing")
  else if name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") > 0 | name~left(1) == "." then
    out~append("Name has a character that is not a letter, a digit, '.', '_' or '-'")
  main = self~main
  if main == "" then out~append("Main is missing")
  else if \self~safePath(main) then out~append("Main is not a path inside the application")
  return out

/* a relative path with no ".." part */
::method safePath
  use strict arg path
  path = path~changeStr("\", "/")
  if path == "" | path~left(1) == "/" then return .false
  do part over path~makeArray("/")
    if part == ".." then return .false
  end
  return .true

::method module_version
  return "0.1-dev20"
::method module_lastChanged
  return "2026-12-31"
