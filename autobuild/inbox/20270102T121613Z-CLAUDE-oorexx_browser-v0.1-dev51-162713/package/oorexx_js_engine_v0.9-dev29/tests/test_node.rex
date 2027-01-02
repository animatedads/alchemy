/* test_node.rex - the engine against Node: every node_cases_N.js runs here, and node_cases_N.txt is what Node wrote.
   A line that we know to differ stands in node_known.txt with our own text; a known line that comes right is reported
   too, so that the list stays short. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse source . . me
here = left(me, lastpos("/", me~translate("/", "\")))
dummy = value("TZ", "UTC", "ENVIRONMENT")
known = .table~new
do line over linesOf(here"node_known.txt")
  if line \== "" then known[line] = 0
end
bad = 0
count = 0
do part = 1 to 10
  engine = .Rexxmas~new
  dummy = engine~run("globalThis.said = []; var show = x => typeof x === 'string' ? x : Object.is(x, -0) ? '-0' : String(x);" ,
    "console.log = (...x) => { said.push(x.map(show).join(' ')); };")
  dummy = engine~run(whole(here"node_cases_"part".js"))
  got = engine~eval("said.join('\n')")~value~makeArray("0A"x)
  want = linesOf(here"node_cases_"part".txt")
  do i = 1 to max(want~items, got~items)
    count = count + 1
    if got[i] == want[i] then iterate
    key = part i got[i]
    if known~hasIndex(key) then do
      known[key] = 1
      iterate
    end
    bad = bad + 1
    say "FAIL test_node" part i", wanted:" want[i]
    say "                 have:" got[i]
  end
end
do line over known
  if known[line] then iterate
  bad = bad + 1
  say "FAIL test_node, no longer so, take it out of node_known.txt:" line
end
if count < 1950 then do
  bad = bad + 1
  say "FAIL test_node, only" count "lines"
end
if bad > 0 then exit 1
say "PASS test_node ("count "lines as Node has them, but for the" known~items "in node_known.txt)"
exit 0
::routine whole
  use strict arg name
  file = .stream~new(name)~~open("read")
  text = file~charin(1, file~chars)
  file~close
  return text
::routine linesOf
  use strict arg name
  return whole(name)~makeArray("0A"x)
::requires "Rexxmas.cls"
