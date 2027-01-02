/* unicode.rex FILE RUNTIME - the whole table of src/CilUnicode.cls against what unicode.cs printed on .NET 8 or 9 (RUNTIME 8), 10 or 11 (RUNTIME 10).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
parse arg f as
if as=="" then do; say "unicode.rex FILE RUNTIME"; exit 2; end
call time "R"; bad=0; n=0
do 1
  s=.stream~new(f); last=-1; from=0
  seenL=.set~new; seenU=.set~new; seenN=.set~new; seenW=.set~new
  do l over s~makearray
    parse var l k a b; n=n+1
    select case k
      when "C" then do; if from<65536 & last>=0 then do i=from to a-1; if .CilUnicode~category(i,as)\=last then bad=bad+1; end; from=a; last=b; end
      when "L" then do; seenL~put(a); if .CilUnicode~lower(a)\=b then bad=bad+1; end
      when "U" then do; seenU~put(a); if .CilUnicode~upper(a)\=b then bad=bad+1; end
      when "N" then do; seenN~put(a); if .CilUnicode~number(a)\=b then bad=bad+1; end
      when "W" then do; seenW~put(a); if \.CilUnicode~isSpace(a) then bad=bad+1; end
      otherwise nop
    end
  end
  do i=from to 65535; if .CilUnicode~category(i,as)\=last then bad=bad+1; end
  do i=0 to 65535
    if \seenL~hasIndex(i) then if .CilUnicode~lower(i)\=i then bad=bad+1
    if \seenU~hasIndex(i) then if .CilUnicode~upper(i)\=i then bad=bad+1
    if \seenW~hasIndex(i) then if .CilUnicode~isSpace(i) then bad=bad+1
    if \seenN~hasIndex(i) then if .CilUnicode~number(i)\=-1 then bad=bad+1
  end
end
say n "lines," bad "wrong," time("E") "s"
exit bad>0
::requires "CilUnicode.cls"
