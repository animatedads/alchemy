/* test_second.rex - a second engine in one program has prototypes of its own. It stands alone since
   1 Jan 2027: on Autobuild (ooRexx 5.3.0 r13762) test_collections failed twice, in packages dev27 and dev39,
   in the lines after the second engine was made, each time because a value had turned into another one.
   Here (r14252) 160 runs had no failure. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
one = .Rexxmas~new
two = .Rexxmas~new
say "-- two engines"
if two~eval("Map.prototype")~identityHash == one~eval("Map.prototype")~identityHash then do
  say "FAIL test_second: one prototype for both"
  exit 1
end
m = .JSCollections~callNative("Map", two~interpreter, .JSUndefined~instance, .array~new, 1, two~eval("Map"))
if m~getProto~identityHash \== two~eval("Map.prototype")~identityHash then do
  say "FAIL test_second: a map of the second engine is not of its class"
  exit 1
end
say "PASS test_second (2 checks)"
exit 0
::requires "Rexxmas.cls"
