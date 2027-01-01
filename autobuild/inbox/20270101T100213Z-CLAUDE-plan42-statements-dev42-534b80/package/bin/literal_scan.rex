#!/usr/bin/env rexx
/* literal_scan.rex -- find a string followed directly by the name x or b.
   ooRexx reads "abc"x as a hexadecimal literal and "01"b as a binary one, so
   a string, then the name x, then ~when, is a syntax error or, worse, a wrong value.

     rexx bin/literal_scan.rex FILE [FILE ...]

   Return code 0 when nothing is found, 1 when something is.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 30 Dec 2026. */
bad = 0
do file over .sysCArgs
  if \SysFileExists(file) then do
    say "no such file:" file
    bad = bad + 1
    iterate
  end
  s = .stream~new(file)
  lines = s~arrayIn
  s~close
  do n = 1 to lines~items
    line = lines[n]
    i = 1
    do while i <= line~length
      ch = line~subchar(i)
      if ch \== '"' & ch \== "'" then do
        i = i + 1
        iterate
      end
      close = line~pos(ch, i + 1)
      if close == 0 then leave
      body = line~substr(i + 1, close - i - 1)
      after = line~subchar(close + 1)~upper
      next = line~subchar(close + 2)
      if (after == "X" | after == "B") & \isNameChar(next) then do
        hex = (body \== "" & body~verify("0123456789abcdefABCDEF ") == 0)
        if next == "~" | \hex then do
          say file":"n":" line~strip~left(110)
          bad = bad + 1
        end
      end
      i = close + 1
    end
  end
end
if bad > 0 then exit 1
exit 0

isNameChar: procedure
  use arg ch
  if ch == "" then return .false
  return ch~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.!?") == 0
