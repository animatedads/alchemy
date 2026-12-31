/* test_door.rex - the door for files of the Linux system calls, with a linked program for Power.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The program is tests/witness/pase_door.c, built by tests/witness/pase_door.sh; its bytes stand below as hexadecimal,
 * so that the test needs no compiler. */
passed = 0; failed = 0
elf = x2c(.resources~elf~makeString("L", ""))
call check "the bytes are an ELF file for ppc64", .AsmElf~isElf(elf) & .AsmElf~read(elf, "")~chip == "ppc64"
m = machine(elf, "/nowhere" || "0A"x); how = ended(m)
call check "without a door, open is refused by name", how == "REFUSED" & m~fault~code == "NOT_MODELLED" & m~fault~message~pos("door for files") > 0, how
d = .TestDoor~new; d~files["/data/a.txt"] = "hello, pase" || "0A"x || "second line" || "0A"x
m = machine(elf, "/data/a.txt" || "0A"x); m~environment~door = d; how = ended(m)
call check "the program runs to its exit", how == "EXITED" & m~environment~exitCode = 0, how
out = m~environment~output~makeArray("0A"x)
call check "read from a file of the door", out[1] == "HELLO, PASE" & out[2] == "SECOND LINE", m~environment~output
call check "lseek to the start, and read again", out[3] == "hello", m~environment~output
call check "open with O_CREAT and write to a file of the door", d~files["/tmp/count.txt"] == "24" || "0A"x, d~files["/tmp/count.txt"]
call check "a call that fails: SO of CR0 is set and R3 has the error number", out[4] == "close of 99: EBADF", m~environment~output
call check "every file was closed", d~opened~items = 0
m = machine(elf, "/nowhere" || "0A"x); m~environment~door = .TestDoor~new; how = ended(m)
call check "open of a file that is not there: ENOENT, and the program says so", how == "EXITED" & m~environment~exitCode = 2 & m~environment~output == "cat: cannot open /nowhere" || "0A"x, how m~environment~output
m = machine(elf, "/data/a.txt" || "0A"x); m~environment~door = d; ignore = m~run(60); before = m~environment~output; ignore = m~run(400); do while m~steps > 60; ignore = m~back; end
call check "stepping back takes the output back (what went through the door stays with the host)", m~environment~output == before & m~steps = 60
say passed "passed," failed "failed"
exit failed > 0
machine: procedure
  use arg elf, input
  p = .AsmElf~read(elf, ""); return .AsmMachines~machineFor(.AsmMachines~newCpu(p~chip), p, input, "paged", 50000)
ended: procedure
  use arg m
  return m~run(200000)
check: procedure expose passed failed
  if arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); if arg(3, "E") then say "   got:" arg(3); return
/* files as strings; descriptors from 3 */
::class TestDoor
::attribute files
::attribute opened
::method init
  expose files opened
  files = .directory~new; opened = .directory~new
::method open
  expose files opened
  use arg path, flags, mode
  if \files~hasIndex(path) then do; if flags % 64 // 2 = 0 then return -2; files[path] = ""; end
  if flags % 512 // 2 = 1 then files[path] = ""
  do fd = 3 while opened~hasIndex(fd); end
  opened[fd] = .array~of(path, 0); return fd
::method close
  expose opened
  use arg fd
  if \opened~hasIndex(fd) then return -9
  opened~remove(fd); return 0
::method read
  expose files opened
  use arg fd, n
  if \opened~hasIndex(fd) then return .array~of(-9, "")
  o = opened[fd]; d = files[o[1]]~substr(o[2] + 1, min(n, max(0, files[o[1]]~length - o[2]))); o[2] = o[2] + d~length
  return .array~of(d~length, d)
::method write
  expose files opened
  use arg fd, data
  if \opened~hasIndex(fd) then return -9
  o = opened[fd]; files[o[1]] = files[o[1]]~left(o[2]) || data || files[o[1]]~substr(o[2] + data~length + 1); o[2] = o[2] + data~length
  return data~length
::method seek
  expose files opened
  use arg fd, offset, origin
  if \opened~hasIndex(fd) then return -9
  o = opened[fd]; base = 0; if origin = 1 then base = o[2]; if origin = 2 then base = files[o[1]]~length
  if base + offset < 0 then return -22
  o[2] = base + offset; return o[2]
::method remove
  expose files
  use arg path
  if \files~hasIndex(path) then return -2
  files~remove(path); return 0
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
::resource elf
7F454C460202010000000000000000000002001500000001000000001000000000000000000000400000000000000608000000020040003800030040
00040003000000010000000700000000000002000000000010000000000000001000000000000000000003E800000000000003E80000000000000100
6474E5520000000400000000000002000000000010000000000000001000000000000000000003E800000000000003E800000000000000016474E551
000000060000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000003C4C0001384283E0FB41FFD0FB61FFD83881FF5038A0007F38600000
38000003FB81FFE0FBA1FFE8FBC1FFF04400000240E300087C6300D03BC000002C23000038A00000408100347C6903A638C1FF4F6000000060000000
60000000600000008CE600012807000A4182001038A500014200FFF07C651B787FC429AE7C8323783880000038A00000380000054400000240E30008
7C6300D07C7E1B782C2300003F62FFFF408000903BBB7FC838A0001138600001380000043B81FF4F389D00114400000240E300087C6300D038600000
8C9C000138630001280400004082FFF438A3FFFF3881FF5038600001380000044400000240E300087C6300D07FA4EB7838A000013860000138000004
4400000240E300087C6300D03880000038A0000038600002380000014400000240E300087C6300D03881FF1038A000407FC3F3783800000344000002
40E300087C6300D02C230000408100903BA1FF0F7C651B783B4000003B800001480000446000000038600001380000044400000240E300087C6300D0
7F45D21438A000407FC3F378380000034400000240E300087C6300D07C651B782C23000040810040282500017C65E05E7C6903A67FA3EB7848000008
4240FFB08CC3000138E6FF9F54E7063E280700194181FFEC38C6FFE098C300004BFFFFE03B4000003B81FF107FC3F3783880000038A0000038000013
4400000240E300087C6300D03BBB7FC838A000057FC3F378380000037F84E3784400000240E300087C6300D07C651B78386000013800000444000002
40E300087C6300D03B7D00027FA4EB7838A0000138600001380000044400000240E300087C6300D03880000038A000007FC3F3783800000644000002
40E300087C6300D03880024138A001A47F63DB78380000054400000240E300087C6300D07C7E1B783C6033333C80199938A000033800000460633333
608499997863100A788400CA6463CCCC648499996063CCCD6084999A7C7A18127863E8C27C8320121C84000A7C8418501C63000A608400309881FF10
7F84E3787C63D050606300309861FF113860000A9861FF127FC3F3784400000240E300087C6300D03880000038A000007FC3F3783800000644000002
40E300087C6300D038600063380000064400000240E300087C6300D02C23FFF740820020389D002338A0001338600001380000044400000240E30008
7C6300D03880000038A0000038600000380000014400000240E300087C6300D0EBC1FFF0EBA1FFE8EB81FFE0EB61FFD8EB41FFD04E80002000000000
00000000000000000A002F746D702F636F756E742E747874006361743A2063616E6E6F74206F70656E2000636C6F7365206F662039393A2045424144
460A007F00000000100083E0002E74657874002E6272616E63685F6C74002E7368737472746162000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000010000000100000000
000000070000000010000000000000000000020000000000000003E80000000000000000000000000000002000000000000000000000000700000001
000000000000000300000000100003E800000000000005E8000000000000000000000000000000000000000000000008000000000000000000000012
000000030000000000000000000000000000000000000000000005E8000000000000001C000000000000000000000000000000010000000000000000
::END
