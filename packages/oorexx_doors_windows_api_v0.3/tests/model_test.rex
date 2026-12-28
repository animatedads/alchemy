passed = 0
session = .DoorsSession~new("windows-10-x64")
call check session~fileAttributes("C:\") = 16, "root directory attributes"
call check session~fileAttributes("C:\WINDOWS") = 16, "seeded Windows directory"
call check session~fileAttributes("C:\missing.txt") = 4294967295, "missing file sentinel"
call check session~lastError = 2, "missing leaf error"
session~addFile("C:\notes.txt")
call check session~fileAttributes("c:/NOTES.txt") = 32, "case-insensitive normalized path"
h1 = session~createFile("C:\notes.txt", 3, 0, 1)
call check h1 = 4096 & session~fileType(h1) = 1, "open handle and file type"
h2 = session~createFile("C:\notes.txt", 3, 7, 1)
call check h2 = -1 & session~lastError = 32, "share violation sets ERROR_SHARING_VIOLATION"
call check session~closeHandle(h1) = 1 & session~fileType(h1) = 0 & session~lastError = 6, "closed handle becomes invalid"
call check session~createDirectory("C:\work") = 1, "create directory"
session~addFile("C:\work\draft.txt")
call check session~moveFile("C:\work\draft.txt", "C:\work\final.txt") = 1, "move virtual file"
call check session~setFileAttributes("C:\work\final.txt", 160) = 1 & session~fileAttributes("C:\work\final.txt") = 160, "set virtual attributes"
call check session~deleteFile("C:\work\final.txt") = 1 & session~removeDirectory("C:\work") = 1, "delete and remove empty directory"
say "12 Doors model assertions passed"
exit 0

::routine check
  use strict arg condition, description
  if \condition then do
    say "FAIL" description
    exit 1
  end
  say "PASS" description

::requires "../DoorsProfile.cls"
