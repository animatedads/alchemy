/* test_tls.rex FOLDER - opens what make_transcripts.py recorded. Code: Claude (Opus 5.6). */
parse arg folder
n = 0; bad = 0
do name over .array~of("t13", "t13big", "t12a", "t12b", "t12c")
  t = .TlsTranscript~new(get(name".up"), get(name".down"), keys(name))
  call check name "opens:" t~version t~cipher t~reason, t~ok
  call check name "gives the answer byte for byte", t~server == get(name".answer")
  call check name "gives the request", t~client~pos("GET /secret-page HTTP/1.1") = 1
end
t = .TlsTranscript~new(get("t12cbc.up"), get("t12cbc.down"), keys("t12cbc"))
call check "a CBC suite is refused with its reason:" t~reason, \t~ok & t~reason~pos("cipher suite") = 1
/* a byte changed in the answer, a key of another connection, a stream cut short */
down = get("t13.down")
spoilt = down~overlay(bitxor(down~substr(down~length - 40, 1), "01"x), down~length - 40)
t = .TlsTranscript~new(get("t13.up"), spoilt, keys("t13"))
call check "a changed byte gives no text:" t~reason, \t~ok & t~server == ""
t = .TlsTranscript~new(get("t13.up"), down, keys("t13big"))
call check "another connection's keys give no text", \t~ok & t~server == ""
b = get("t13big.down"); full = get("t13big.answer")
t = .TlsTranscript~new(get("t13big.up"), b~left(b~length % 2), keys("t13big"))
call check "a cut stream gives what came whole", t~ok & t~server~length > 0 & full~left(t~server~length) == t~server
do junk over .array~of("", "GET / HTTP/1.1", copies("16"x, 500), "1603010005"x || "0100000100"x)
  t = .TlsTranscript~new(junk, junk, keys("t13")); call check "junk is refused:" t~reason, \t~ok
end
say word("PASS FAIL", 1 + (bad > 0)) "test_tls (" || n "checks," bad "bad)"
exit bad > 0
check: procedure expose n bad
  use arg what, good
  n = n + 1
  if \good then do; bad = bad + 1; say "FAIL" what; end
  return
get: procedure expose folder
  use arg f
  s = .stream~new(folder"/"f); s~open("read"); d = s~charin(1, s~chars); s~close
  return d
keys: procedure expose folder
  use arg f
  d = .directory~new
  do line over get(f".keys")~makearray("0a"x)
    if line~words = 3 then d[line~word(1)] = line~word(3)
  end
  return d
::requires "TlsOpen.cls"
