/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesWorkbook.cls: the estate's workbook writer (ChatGPT, unchanged),   */
/* which makes its folders and its archive with the shell's mkdir and zip.    */
/* A phone and a web page have neither, so here the parts are kept in memory  */
/* and written as one archive (stored, not compressed) in plain ooRexx.       */

::class NotNotesWorkbookWriter public subclass SpreadsheetNewWorkbookWriter
::method init
  expose parts names
  parts = .directory~new
  names = .array~new
  forward class (super)
::method mkdir
  use arg path
  return
::method removeTree
  expose parts names
  use arg path
  parts = .directory~new
  names = .array~new
::method writeText
  expose parts names
  use arg path, text
  if \parts~hasIndex(path) then names~append(path)
  parts[path] = text
::method zipDirectory
  use arg root, path
  self~archive(root, path)
::method zipOds                     -- its mimetype is written first, so it is first here
  use arg root, path
  self~archive(root, path)
::method archive private
  expose parts names
  use strict arg root, path
  out = .mutableBuffer~new
  list = .mutableBuffer~new
  do full over names
    name = full~substr(root~length + 2)
    text = parts[full]
    size = self~little(text~length, 4)
    /* version 20, names in UTF-8, stored, 1 January 1980 */
    about = "14000008"x || "0000"x || "00002100"x || self~little(self~crc(text), 4) || size || size || self~little(name~length, 2) || "0000"x
    at = self~little(out~length, 4)
    out~append("504b0304"x, about, name, text)
    list~append("504b0102"x, "1400"x, about, "0000"x, "0000"x, "0000"x, "00000000"x, at, name)
  end
  count = self~little(names~items, 2)
  ending = "504b0506"x || "00000000"x || count || count || self~little(list~length, 4) || self~little(out~length, 4) || "0000"x
  stream = .stream~new(path)
  if stream~open("write replace") \== "READY:" then raise syntax 93.900 array ("The file could not be written:" path)
  stream~charOut(out~string || list~string || ending)
  stream~close
::method little private             -- a whole number, its lowest byte first
  use strict arg number, bytes
  numeric digits 12
  return number~d2c(bytes)~reverse
::method crc private                -- CRC-32, as archives use it
  use strict arg text
  numeric digits 12
  table = self~class~table
  value = "ffffffff"x
  do c over text~makeArray("")
    value = bitxor("00"x || value~left(3), table[c2d(bitxor(value~right(1), c)) + 1])
  end
  return c2d(bitxor(value, "ffffffff"x))
::method table class
  expose table
  if var("TABLE") then return table
  numeric digits 12
  table = .array~new
  do i = 0 to 255
    value = i
    do 8
      odd = value // 2
      value = value % 2
      if odd then value = c2d(bitxor(value~d2c(4), "edb88320"x))
    end
    table~append(value~d2c(4))
  end
  return table
::method module_version
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::requires "SpreadsheetInterchange.cls"
