/* mvsprogram.rex PROGRAM.asm SET.bms OUT.jcl LIBRARY [USER=x,PASSWORD=y] -- a program and its screen as one job for MVS.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg source bms out library user
if library == "" then do; say "rexx mvsprogram.rex PROGRAM.asm SET.bms OUT.jcl LIBRARY [USER=x,PASSWORD=y]"; exit 2; end
t = .Bms3270Target~new; name = filespec("name", source)~makeArray(".")[1]~upper
file = t~read(filespec("name", bms)~makeArray(".")[1], .stream~new(bms)~arrayIn)
g = .Tso3270~new(t)
s = .stream~new(out); s~open("write replace")
n = 0; do l over g~job(name, library, g~program(.stream~new(source)~arrayIn, file), user~strip); s~lineOut(l); n += 1; end
s~close; say out":" n "cards"
::requires "Tso3270.cls"
