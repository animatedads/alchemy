/* CornermanFs.cls -- dev16: file work and archives with no shell. Cornerman
 * runs in a RexxOS MI, which has no shell and no build tools, so directories,
 * modes, copies and removals go through oorexx_posix (RxUnixSys) and
 * RexxUtil, and snapshots and tenant exports are CMARCHIVE/1 files that
 * Cornerman writes and reads itself.
 *
 *  Architecture: Tom Dyer (9 Dec 2026: everything runs on MIs, always).
 *  Code:         Claude (Opus 5.5), 2026-12-09
 *  Expectations: tests/noshell/expected.txt NS01-NS09 (REQ-00009009)
 *  Kit:          oorexx_posix_v0.1-dev1 (Posix: mkdir, chmod, statBasic,
 *                unlink, removeDirectory, listDirectory), RexxUtil
 *                (SysFileTree, SysFileCopy, SysIsFileLink, SysIsFileDirectory),
 *                oorexx_archive v0.1-dev1 (ZipWriter, ZipArchive~extractFresh).
 *
 *  dev17: CmArchive is now a thin walker over oorexx_archive v0.1-dev1 (ZIP,
 *  Stored entries); dev16's own CMARCHIVE/1 format was a copy beside that
 *  estate tool and is gone (REQ-00009175, REQ-00009193).
 */

::requires "Posix.cls"
::requires "Archive.cls"

::class CmFs public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-24"

::method posix class
  expose px
  if \var("px") then px = .Posix~new
  return px

::method lastProblem class
  expose problem
  if \var("problem") then problem = ""
  return problem

::method fail class
  expose problem
  use strict arg code, path
  problem = code path
  return .false

::method ok class
  expose problem
  problem = ""
  return .true

::method appendLine class
  /* dev33 (AP01): add one line at the end of a file, .true when it is written.  The lineout function, and not a
     stream opened with write and append: on a 9p share that wrote at a wrong place (grid chat, REQ-00014237). */
  use strict arg path, line
  numeric digits 20
  signal on notready name failed
  was = 0
  if .File~new(path)~exists then was = .File~new(path)~length
  /* dev34 (AP03): after a full disk or a power cut the file may end in half a line; the new one does not join it */
  if was > 0 then do
    last = charin(path, was, 1)
    call lineout path
    if last \== "0a"x then line = "0a"x || line
  end
  call lineout path, line
  call lineout path
  /* on a full disk ooRexx reports no error, not even at the close: only the file's length tells */
  if .File~new(path)~length \= was + line~length + 1 then return self~fail("APPEND", path)
  return self~ok
failed:
  call stream path, "c", "close"
  return self~fail("APPEND", path)

::method makeDirs class
  /* every missing directory of path, mode rwxr-xr-x */
  use strict arg path
  if path = "" then return self~ok
  if SysIsFileDirectory(path) then return self~ok
  sep = .File~separator
  parts = path~makeArray(sep)
  built = ""
  if path~left(1) == sep then built = ""
  do i = 1 to parts~items
    if parts[i] == "" then iterate
    built = built || sep || parts[i]
    if i = 1 & path~left(1) \== sep then built = parts[i]
    if SysIsFileDirectory(built) then iterate
    r = self~posix~mkdir(built, 493)
    if \SysIsFileDirectory(built) then return self~fail("FS_MKDIR", built)
  end
  return self~ok

::method setMode class
  /* mode as three octal digits, e.g. "600" */
  use strict arg file, octal
  if octal~length <> 3 | octal~verify("01234567") > 0 then return self~fail("FS_CHMOD", file)
  perm = ""
  do i = 1 to 3
    d = octal~substr(i, 1)
    perm = perm || .CmFs~rwx(d)
  end
  r = self~posix~chmod(file, perm)
  if \r~ok then return self~fail("FS_CHMOD", file)
  return self~ok

::method rwx class
  use strict arg d
  bits = x2b(d2x(d, 1))~right(3)
  out = ""
  if bits~substr(1, 1) = "1" then out = out || "r"
  else out = out || "-"
  if bits~substr(2, 1) = "1" then out = out || "w"
  else out = out || "-"
  if bits~substr(3, 1) = "1" then out = out || "x"
  else out = out || "-"
  return out

::method modeOf class
  /* three octal digits, or "?" when the file cannot be read */
  use strict arg file
  r = self~posix~statBasic(file)
  if \r~ok then return "?"
  perm = r~value~permissions~right(9)
  if perm~length <> 9 then return "?"
  out = ""
  do i = 0 to 2
    v = 0
    if perm~substr(i * 3 + 1, 1) \== "-" then v = v + 4
    if perm~substr(i * 3 + 2, 1) \== "-" then v = v + 2
    if perm~substr(i * 3 + 3, 1) \== "-" then v = v + 1
    out = out || v
  end
  return out

::method removeTree class
  /* a file, a link (never followed) or a directory and all it holds */
  use strict arg path
  if path = "" then return self~fail("FS_REMOVE", path)
  if SysIsFileLink(path) then do
    r = self~posix~unlink(path)
    if SysIsFileLink(path) then return self~fail("FS_REMOVE", path)
    return self~ok
  end
  if SysIsFileDirectory(path) then do
    l = self~posix~listDirectory(path)
    if \l~ok then return self~fail("FS_REMOVE", path)
    sep = .File~separator
    do name over l~value~entries
      if \self~removeTree(path || sep || name) then return .false
    end
    r = self~posix~removeDirectory(path)
    if SysIsFileDirectory(path) then return self~fail("FS_REMOVE", path)
    return self~ok
  end
  if \SysFileExists(path) then return self~ok
  r = self~posix~unlink(path)
  if SysFileExists(path) then return self~fail("FS_REMOVE", path)
  return self~ok

::method copyTree class
  /* every directory and file of src into dst, byte for byte */
  use strict arg src, dst
  sep = .File~separator
  if \SysIsFileDirectory(src) then return self~fail("FS_COPY", src)
  if \self~makeDirs(dst) then return .false
  call SysFileTree src || sep || "*", "d.", "DSO"
  do i = 1 to d.0
    if \self~makeDirs(dst || d.i~substr(src~length + 1)) then return .false
  end
  call SysFileTree src || sep || "*", "f.", "FSO"
  do i = 1 to f.0
    if SysFileCopy(f.i, dst || f.i~substr(src~length + 1)) <> 0 then return self~fail("FS_COPY", f.i)
  end
  return self~ok

::method removeSidecars class
  /* SQLite -wal, -shm and -journal files under dir */
  use strict arg dir
  call SysFileTree dir || .File~separator || "*", "f.", "FSO"
  do i = 1 to f.0
    if f.i~right(4) = "-wal" | f.i~right(4) = "-shm" | f.i~right(8) = "-journal" then
      if \self~removeTree(f.i) then return .false
  end
  return self~ok

/* ------------------------------------------------------------------ */
/* dev17: archives are ZIP files written and read by the estate's
   oorexx_archive v0.1-dev1 (ChatGPT): ZipWriter, and ZipArchive~extractFresh
   with its path policy, CRC-32 and size checks. CmArchive only walks the
   tree (refusing links), names the entries and maps refusals to Cornerman's
   codes. Entries are Stored: oorexx_compress's DEFLATE is pure ooRexx and
   too slow for snapshots (measured; reported to its owner). dev16's own
   CMARCHIVE/1 format is gone; such a file, like a dev15 .tar.gz, is refused
   as SNAPSHOT_FORMAT. */
::class CmArchive public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-09"

::method lastReason class
  expose reason
  if \var("reason") then reason = ""
  return reason

::method note class
  expose reason
  use strict arg code, text = ""
  reason = text
  return code

::method write class
  /* the directory's files as one ZIP file; "OK" or a code */
  use strict arg srcDir, file
  sep = .File~separator
  dirs = .array~new
  call SysFileTree srcDir || sep || "*", "d.", "DSO"
  do i = 1 to d.0
    dirs~append(d.i~substr(srcDir~length + 2)~changeStr(sep, "/"))
  end
  files = .array~new
  call SysFileTree srcDir || sep || "*", "f.", "FSO"
  do i = 1 to f.0
    files~append(f.i~substr(srcDir~length + 2)~changeStr(sep, "/"))
  end
  dirs = dirs~sort
  files = files~sort
  /* a link is never followed into an archive */
  do rel over dirs
    if SysIsFileLink(srcDir || sep || rel~changeStr("/", sep)) then return self~note("ARCHIVE_PATH", "a link in the tree:" rel)
  end
  do rel over files
    if SysIsFileLink(srcDir || sep || rel~changeStr("/", sep)) then return self~note("ARCHIVE_PATH", "a link in the tree:" rel)
  end
  tmp = file || ".tmp"
  call SysFileDelete tmp
  signal on syntax name refused
  w = .Archive~zipWriter
  do rel over dirs
    w~addBytes(rel || "/", "", 0)
  end
  do rel over files
    s = .stream~new(srcDir || sep || rel~changeStr("/", sep))
    s~open("read")
    bytes = s~charIn(1, s~chars)
    s~close
    w~addBytes(rel, bytes, 0)
  end
  w~writeFile(tmp)
  signal off syntax
  /* rename does not replace a file here, so an archive being rewritten
     (a purge rebuilding a retained snapshot) is set aside first and put
     back if the new one cannot take its place */
  prev = file || ".prev"
  had = SysFileExists(file)
  if had then do
    call SysFileDelete prev
    if \.File~new(file)~renameTo(.File~new(prev)) then do
      call SysFileDelete tmp
      return self~note("ARCHIVE_WRITE", "cannot set aside" file)
    end
  end
  if \.File~new(tmp)~renameTo(.File~new(file)) then do
    call SysFileDelete tmp
    if had then x = .File~new(prev)~renameTo(.File~new(file))
    return self~note("ARCHIVE_WRITE", "cannot rename into" file)
  end
  if had then call SysFileDelete prev
  return self~note("OK")
refused:
  signal off syntax
  call SysFileDelete tmp
  return self~note("ARCHIVE_WRITE", condition("O")~message)

::method extract class
  /* into destDir, which must not exist yet; "OK" or a code, and on a
     refusal destDir does not remain */
  use strict arg file, destDir
  if \SysFileExists(file) then return self~note("ARCHIVE_BAD", "no archive at" file)
  s = .stream~new(file)
  s~open("read")
  head = s~charIn(1, 11)
  s~close
  if head~left(2) == "1f8b"x then return self~note("SNAPSHOT_FORMAT", "a dev15 tar.gz")
  if head == "CMARCHIVE/1" then return self~note("SNAPSHOT_FORMAT", "a dev16 CMARCHIVE/1 file")
  parent = filespec("location", destDir~strip("T", .File~separator))
  if parent \== "" then if \.CmFs~makeDirs(parent) then return self~note("ARCHIVE_WRITE", .CmFs~lastProblem)
  signal on syntax name refused
  zip = .Archive~openZip(file)
  zip~extractFresh(destDir)
  signal off syntax
  return self~note("OK")
refused:
  signal off syntax
  why = condition("O")~message
  ok = .CmFs~removeTree(destDir)
  return self~note("ARCHIVE_BAD", why)
