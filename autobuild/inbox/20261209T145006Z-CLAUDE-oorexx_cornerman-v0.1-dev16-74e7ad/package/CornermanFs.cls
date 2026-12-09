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
 *                Crypto's SHA256.
 *
 *  CMARCHIVE/1, one file:
 *    CMARCHIVE/1<LF>
 *    D <relative path><LF>                           one per directory
 *    F <size> <sha256 hex> <relative path><LF><bytes><LF>   one per file
 *    END <entries><LF>
 *  Paths use "/", are relative, have no "..", no empty part and no line end.
 *  extract checks everything before it writes anything.
 */

::requires "Posix.cls"
::requires "crypto.cls"

::class CmFs public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-09"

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
::class CmArchive public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-09"
::constant HEADER "CMARCHIVE/1"

::method safePath class
  /* relative, "/"-separated, no "..", no empty part, no line end */
  use strict arg rel
  if rel == "" then return .false
  if rel~left(1) == "/" | rel~left(1) == "\" then return .false
  if rel~pos("0a"x) > 0 | rel~pos("0d"x) > 0 | rel~pos("\") > 0 then return .false
  do part over rel~makeArray("/")
    if part == "" | part == ".." | part == "." then return .false
  end
  return .true

::method write class
  /* the directory's files as one CMARCHIVE/1 file; "OK" or a code */
  use strict arg srcDir, file
  sep = .File~separator
  lf = "0a"x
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
    if SysIsFileLink(srcDir || sep || rel~changeStr("/", sep)) then return "ARCHIVE_PATH"
  end
  do rel over files
    if SysIsFileLink(srcDir || sep || rel~changeStr("/", sep)) then return "ARCHIVE_PATH"
  end
  do rel over dirs
    if \self~safePath(rel) then return "ARCHIVE_PATH"
  end
  do rel over files
    if \self~safePath(rel) then return "ARCHIVE_PATH"
  end
  tmp = file || ".tmp"
  call SysFileDelete tmp
  o = .stream~new(tmp)
  if o~open("write replace") \= "READY:" then return "ARCHIVE_WRITE"
  o~charOut(self~HEADER || lf)
  do rel over dirs
    o~charOut("D" rel || lf)
  end
  do rel over files
    s = .stream~new(srcDir || sep || rel~changeStr("/", sep))
    s~open("read")
    bytes = s~charIn(1, s~chars)
    s~close
    o~charOut("F" bytes~length .SHA256~new(bytes)~digest~lower rel || lf)
    o~charOut(bytes || lf)
  end
  o~charOut("END" (dirs~items + files~items) || lf)
  o~close
  /* rename does not replace a file here, so an archive being rewritten
     (a purge rebuilding a retained snapshot) is set aside first and put
     back if the new one cannot take its place */
  prev = file || ".prev"
  had = SysFileExists(file)
  if had then do
    call SysFileDelete prev
    if \.File~new(file)~renameTo(.File~new(prev)) then do
      call SysFileDelete tmp
      return "ARCHIVE_WRITE"
    end
  end
  if \.File~new(tmp)~renameTo(.File~new(file)) then do
    call SysFileDelete tmp
    if had then x = .File~new(prev)~renameTo(.File~new(file))
    return "ARCHIVE_WRITE"
  end
  if had then call SysFileDelete prev
  return "OK"

::method read class
  /* the checked entries: an array of directories (KIND D/F, PATH, BYTES),
     or a code string when anything is wrong */
  use strict arg file
  if \SysFileExists(file) then return "ARCHIVE_BAD"
  s = .stream~new(file)
  s~open("read")
  data = s~charIn(1, s~chars)
  s~close
  if data~left(2) == "1f8b"x then return "SNAPSHOT_FORMAT"
  lf = "0a"x
  head = self~HEADER || lf
  if data~left(head~length) \== head then return "ARCHIVE_BAD"
  p = head~length + 1
  entries = .array~new
  do forever
    e = data~pos(lf, p)
    if e = 0 then return "ARCHIVE_BAD"
    line = data~substr(p, e - p)
    p = e + 1
    parse var line kind rest
    select
      when kind == "D" then do
        if \self~safePath(rest) then return "ARCHIVE_PATH"
        entries~append(.CmArchive~entry("D", rest, ""))
      end
      when kind == "F" then do
        parse var rest size sha rel
        if \self~safePath(rel) then return "ARCHIVE_PATH"
        if \datatype(size, "W") | size < 0 then return "ARCHIVE_BAD"
        if p + size > data~length then return "ARCHIVE_BAD"
        bytes = data~substr(p, size)
        p = p + size
        if data~substr(p, 1) \== lf then return "ARCHIVE_BAD"
        p = p + 1
        if .SHA256~new(bytes)~digest~lower \== sha then return "ARCHIVE_BAD"
        entries~append(.CmArchive~entry("F", rel, bytes))
      end
      when kind == "END" then do
        if rest \== entries~items then return "ARCHIVE_BAD"
        if p <> data~length + 1 then return "ARCHIVE_BAD"
        return entries
      end
      otherwise return "ARCHIVE_BAD"
    end
  end

::method entry class
  use strict arg kind, rel, bytes
  d = .directory~new
  d~KIND = kind
  d~PATH = rel
  d~BYTES = bytes
  return d

::method extract class
  /* into an empty or new directory; "OK" or a code, nothing written then */
  use strict arg file, destDir
  entries = self~read(file)
  if \entries~isA(.Array) then return entries
  sep = .File~separator
  if \.CmFs~makeDirs(destDir) then return "ARCHIVE_WRITE"
  do e over entries
    target = destDir || sep || e~PATH~changeStr("/", sep)
    if e~KIND == "D" then do
      if \.CmFs~makeDirs(target) then return "ARCHIVE_WRITE"
      iterate
    end
    if \.CmFs~makeDirs(filespec("location", target)) then return "ARCHIVE_WRITE"
    call SysFileDelete target
    o = .stream~new(target)
    if o~open("write replace") \= "READY:" then return "ARCHIVE_WRITE"
    o~charOut(e~BYTES)
    o~close
  end
  return "OK"
