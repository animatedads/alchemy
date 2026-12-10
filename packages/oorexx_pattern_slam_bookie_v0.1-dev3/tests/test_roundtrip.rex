/* test_roundtrip.rex -- Pattern SLAM Bookmaker acceptance test.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 10 December 2026.
   Run from the package root.  For every fixture: encode with bookmaker.rex,
   check the selector byte, check the exact encoded size (the coders are
   deterministic Rexx decimal arithmetic, so any change in behaviour changes
   a size), decode, and compare byte for byte.  Also checks a set of two
   palette images and that encoding over a longer existing file truncates it.
   Prints one PASS/FAIL line per case and a summary; exit 0 only if all pass. */
parse source . . me
root = filespec('location', me) || '../'
fx = root || 'tests/fixtures/'
work = root || 'tests/work/'
call SysMkDir work
call value 'BOOKIE_QUIET', '1', 'ENVIRONMENT'
fails = 0
cases = 0

/* fixture, expected selector, expected encoded bytes (selector included) */
spec = .array~of('source5k.txt T 1868', 'iso6k.json T 770', 'iso6k.xml T 1383', 'page_crop.pbm B 243', 'shapes_crop.ppm P 150', 'tiny.bin S 4')
do line over spec
  parse var line f sel want
  cases = cases + 1
  enc = work || f || '.bkm'
  dec = work || f || '.out'
  address system 'rexx' root || 'bookmaker.rex e' enc fx || f '>/dev/null 2>&1'
  erc = rc
  address system 'rexx' root || 'bookmaker.rex d' enc dec '>/dev/null 2>&1'
  drc = rc
  call checkCase f, erc, drc, enc, sel, want, fx || f, dec
end

/* a set of two related palette images shares one model */
cases = cases + 1
enc = work || 'set.bkm'
address system 'rexx' root || 'bookmaker.rex e' enc fx || 'set_a.ppm,' || fx || 'set_b.ppm >/dev/null 2>&1'
erc = rc
address system 'rexx' root || 'bookmaker.rex d' enc work || 'set.out >/dev/null 2>&1'
drc = rc
ok = checkCase('set_a+set_b', erc, drc, enc, 'P', 127, fx || 'set_a.ppm', work || 'set.out.1')
if ok then do
  if \sameFile(fx || 'set_b.ppm', work || 'set.out.2') then do
    say 'FAIL set_b: second image of the set differs'
    fails = fails + 1
  end
end

/* overwriting a longer existing file must truncate it (dev3 fix) */
cases = cases + 1
enc = work || 'overwrite.bkm'
call stream enc, 'c', 'open write replace'
call charout enc, copies('X', 5000)
call stream enc, 'c', 'close'
address system 'rexx' root || 'bookmaker.rex e' enc fx || 'iso6k.json >/dev/null 2>&1'
erc = rc
address system 'rexx' root || 'bookmaker.rex d' enc work || 'overwrite.out >/dev/null 2>&1'
drc = rc
call checkCase 'overwrite-longer-file', erc, drc, enc, 'T', 770, fx || 'iso6k.json', work || 'overwrite.out'

if fails = 0 then say 'PASS' cases 'round-trip cases: exact decode, selector and size'
else say 'FAIL' fails 'of' cases 'cases'
exit (fails > 0)

checkCase: procedure expose fails
  use arg name, erc, drc, enc, sel, want, orig, dec
  if erc \= 0 then do
    say 'FAIL' name': encode rc='erc
    fails = fails + 1
    return .false
  end
  if drc \= 0 then do
    say 'FAIL' name': decode rc='drc
    fails = fails + 1
    return .false
  end
  size = chars(enc)
  first = charin(enc, 1, 1)
  call stream enc, 'c', 'close'
  if first \== sel then do
    say 'FAIL' name': selector' first', expected' sel
    fails = fails + 1
    return .false
  end
  if size \= want then do
    say 'FAIL' name': encoded' size 'bytes, expected' want
    fails = fails + 1
    return .false
  end
  if \sameFile(orig, dec) then do
    say 'FAIL' name': decoded bytes differ from the original'
    fails = fails + 1
    return .false
  end
  say 'PASS' name': bookie' sel',' size 'bytes, exact'
  return .true

sameFile: procedure
  use arg a, b
  if \.File~new(b)~exists then return .false
  x = charin(a, 1, chars(a)); call stream a, 'c', 'close'
  y = charin(b, 1, chars(b)); call stream b, 'c', 'close'
  return x == y
