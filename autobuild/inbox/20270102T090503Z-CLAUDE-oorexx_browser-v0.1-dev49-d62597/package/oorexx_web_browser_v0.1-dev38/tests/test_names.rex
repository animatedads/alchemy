/* test_names.rex - the engine and the browser each read host names (JSHostName, WebHost): they must agree, or a script
   could show one host and the browser ask another. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse source . . me
n = 0
bad = 0
do line over .stream~new(left(me, lastpos("/", me~translate("/", "\\"))) || "host_names.txt")~arrayIn
  host = line~x2c
  n = n + 1
  if .WebHost~ascii(host) == .JSHostName~ascii(host) then iterate
  bad = bad + 1
  say "FAIL" host "browser" .WebHost~ascii(host) "engine" .JSHostName~ascii(host)
end
if .WebHost~ascii("2130706433") \== "127.0.0.1" then do
  bad = bad + 1
  say "FAIL 2130706433 is" .WebHost~ascii("2130706433")
end
if n < 40 | bad > 0 then do
  say "FAIL test_names" n bad
  exit 1
end
say "PASS test_names ("n "names)"
::requires "Browser.cls"
