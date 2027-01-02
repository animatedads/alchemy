/* world.rex FOLDER -- a made-up estate: a library in three versions, and projects that use it. */
parse arg root
q = '"'
call SysMkDir root
call lib "0.1-dev1", "old", "numbers 1", .false
call lib "0.1-dev2", "old", "numbers 2", .false
call lib "0.1-dev3", "new", "numbers 3", .true
one = charIn(root"/old/numbers_v0.1-dev1/src/Numbers.cls", 1, 10000)
call stream root"/old/numbers_v0.1-dev1/src/Numbers.cls", "C", "CLOSE"
two = charIn(root"/old/numbers_v0.1-dev2/src/Numbers.cls", 1, 10000)
call stream root"/old/numbers_v0.1-dev2/src/Numbers.cls", "C", "CLOSE"
/* till: its own copy, self contained, with a history */
call project "till", "0.1-dev9", '"${PACKAGE_ROOT}/src"', 'if .Numbers~double(4) \= 8 then exit 1'
call put "projects/till_v0.1-dev9/src/Numbers.cls", one
call put "projects/till_v0.1-dev9/README.md", "till 0.1-dev9 holds numbers 0.1-dev1. Not to be mixed up with 0.1-dev90."
call put "projects/till_v0.1-dev9/CHANGELOG.md", "0.1-dev9: numbers 0.1-dev1 taken in."
call put "projects/till_v0.1-dev9/VERSION.txt", "0.1-dev9"
call put "projects/till_v0.1-dev9/VALIDATION.txt", "Tested with numbers 0.1-dev1: PASS."
call put "projects/till_v0.1-dev9/notes_v0.1.md", "numbers 0.1-dev1 came in here."
address system "cd" root"/projects/till_v0.1-dev9 && find . -type f -not -name '*.sha256' | sort | xargs sha256sum > MANIFEST.sha256"
/* crane: its manifest asks for one version and a page names another; raft: nobody can tell */
call project "crane", "1.0", '"${REPO_ROOT}/packages/numbers_v0.1-dev2/src"', 'if .Numbers~double(4) \= 8 then exit 1'
call put "projects/crane_v1.0/README.md", "With numbers 0.1-dev1."
call put "projects/crane_v1.0/SHA256SUMS", copies("0", 64)"  README.md"
call project "raft", "1.0", '"${PACKAGE_ROOT}/src"', "exit 0", "no"
call put "projects/raft_v1.0/a.txt", "numbers 0.1-dev1"
call put "projects/raft_v1.0/b.txt", "numbers 0.1-dev2"
/* oven: names a number that is the same as its own, and is that of another thing */
call project "oven", "0.1-dev2", '"${PACKAGE_ROOT}/src"', 'if .Numbers~name == "x" | "0.1-dev2" \== "0.1" || "-dev" || 2 then exit 1'
call put "projects/oven_v0.1-dev2/src/Numbers.cls", one
/* an older till, which is no longer looked at */
call project "till", "0.1-dev8", '"${PACKAGE_ROOT}/src"', "exit 0"
call put "projects/till_v0.1-dev8/src/Numbers.cls", one
/* scales: from the machine, by its version */
call project "scales", "1.0", '"${REPO_ROOT}/packages/numbers_v0.1-dev2/src"', 'if .Numbers~double(4) \= 8 then exit 1'
/* clock: somebody changed its copy */
call project "clock", "2.3", '"${PACKAGE_ROOT}/lib"', "exit 0"
call put "projects/clock_v2.3/lib/Numbers.cls", two || "0a"x || "/* a hand was here */"
/* lamp: breaks with the new version */
call project "lamp", "0.4", '"${PACKAGE_ROOT}/src"', 'if .Numbers~name \== "numbers 2" then do; say "FAIL the name is another one"; exit 1; end'
call put "projects/lamp_v0.4/src/Numbers.cls", two
/* kettle: failed before anything was done */
call project "kettle", "0.2", '"${PACKAGE_ROOT}/src"', 'say "FAIL it never worked"; exit 1'
call put "projects/kettle_v0.2/src/Numbers.cls", two
/* windows_bell: waits for a build; radio: does not use it; photos: no project; fan: on it already */
call project "windows_bell", "0.1-dev1", '"${PACKAGE_ROOT}/src"', "exit 0"
call put "projects/windows_bell_v0.1-dev1/src/Numbers.cls", two
call project "radio", "0.1-dev1", '"${PACKAGE_ROOT}/src"', "exit 0", "no"
call put "projects/photos/cat.txt", "numbers 0.1-dev1"
call project "fan", "0.1-dev1", '"${PACKAGE_ROOT}/src"', 'if .Numbers~double(4) \= 8 then exit 1'
call SysMkDir root"/projects/fan_v0.1-dev1/src"
do name over .array~of("Numbers.cls", "Digits.cls")
  address system "cp" root"/new/numbers_v0.1-dev3/src/"name root"/projects/fan_v0.1-dev1/src/"
end
/* what the machine has */
call SysMkDir root"/packages"
address system "cp -r" root"/old/numbers_v0.1-dev2" root"/new/numbers_v0.1-dev3" root"/packages/"
exit 0

lib: procedure expose root q
  use arg version, where, name, more
  base = where"/numbers_v"version
  call put base"/integration.json", '{"package":{"name":"numbers","version":"'version'"},"tests":[]}'
  text = "::class Numbers public" || "0a"x || "::method double class" || "0a"x
  if more then text = text || "  return .Digits~twice(arg(1))" || "0a"x
  else text = text || "  return arg(1) * 2" || "0a"x
  text = text || "::method name class" || "0a"x || "  return" q || name || q || "0a"x
  if more then do
    text = text || "::requires" q"Digits.cls"q || "0a"x
    call put base"/src/Digits.cls", "::class Digits public" || "0a"x || "::method twice class" || "0a"x || "  return arg(1) + arg(1)" || "0a"x
  end
  call put base"/src/Numbers.cls", text
  return

project: procedure expose root q
  use arg name, version, path, body, uses = "yes"
  base = "projects/"name"_v"version
  call put base"/integration.json", '{"package":{"name":"'name'","version":"'version'"},"environment":{"rexx_path":{"mode":"replace","entries":['path']}},"tests":[{"name":"works","argv":["rexx","tests/works.rex"],"timeout_seconds":20}]}'
  text = body~changeStr("; ", "0a"x) || "0a"x || "call charOut" q"trace.txt"q"," q"a test was here"q || "0a"x
  if uses == "yes" then text = text || "::requires" q"Numbers.cls"q || "0a"x
  call put base"/tests/works.rex", text
  return

put: procedure expose root
  use arg path, text
  whole = root"/"path
  at = 2
  do forever
    at = whole~pos("/", at)
    if at == 0 then leave
    call SysMkDir whole~left(at - 1)
    at = at + 1
  end
  s = .stream~new(whole)
  s~open("write replace")
  s~charOut(text)
  s~close
  return
