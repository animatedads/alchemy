/* Test of bin/releases.rex on a folder made here: the developer's own
   question first (why is dev43 there when dev47 exists), then the rest. */
parse source . . me
root = me~left(me~lastPos("/"))".."
out = SysTempFileName("/tmp/p42jobs-??????")
call SysMkDir out
shelf = out"/releases of Tom's"
call SysMkDir shelf
call SysMkDir out"/receipts"
checks = 0
/* dev43 passed by the autobuilder; dev44 twice, different; 45, 46 nothing; 47 failed */
call pack "widget", "0.1-dev9", "widget_v0.1-dev9.zip", "nine", "PASS"
call pack "widget", "0.1-dev10", "widget_v0.1-dev10.zip", "ten", "PASS"
call pack "widget", "0.1-dev43", "widget_v0.1-dev43.zip", "a", ""
call receipt "widget", "0.1-dev43", "PASS"
call pack "widget", "0.1-dev44", "widget_v0.1-dev44.zip", "one way", "PASS"
call pack "widget", "0.1-dev44", "widget_v0.1-dev44 (1).zip", "another way", ""
call pack "widget", "0.1-dev45", "widget_v0.1-dev45.zip", "b", ""
call pack "widget", "0.1-dev46", "widget_v0.1-dev46.zip", "c", ""
call pack "widget", "0.1-dev47", "widget_v0.1-dev47.zip", "d", ""
call receipt "widget", "0.1-dev47", "FAIL"
call pack "widget", "0.1", "widget_v0.1.zip", "released", "PASS"
/* the same file downloaded twice; a file whose name lies; a release nobody tagged */
call copy "widget_v0.1-dev43.zip", "widget_v0.1-dev43 (1).zip"
call pack "gadget", "2.0-rc1", "gadget_v1.9.zip", "g", "PASS"
call pack "gadget", "1.9", "gadget_v1.9 (1).zip", "g19", "PASS"
/* not ours */
call text shelf"/somebody.zip", "not a zip"
call strange shelf"/thing_v3.zip"
call SysMkDir shelf"/customers"
call copy "widget_v0.1-dev10.zip", "customers/widget_v0.1-dev10.zip"
/* a repository with one tag */
address system 'cd' q(out) '&& mkdir repo && cd repo && git init -q . && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m x && git tag widget_v0.1'
opts = q("receipts="out"/receipts") q("repo="out"/repo")

before = state()
call run "plan" q(shelf) opts
call check code == 1 & state() == before, "plan moves nothing, and says that something is left for the person"
call check said("widget 0.1-dev44: these claim the same version and differ") & said("gadget 1.9: no release tag was found for it"), "two that differ, and a release without a tag, are asked about"
call check said("its name says 1.9 and its contents say 2.0-rc1"), "a name that lies is said; the contents are believed"
call check said("somebody.zip: it cannot be opened") & said("thing_v3.zip: nothing in it says") & said("customers/widget_v0.1-dev10.zip: it is in a folder that is left alone"), "what is not known to be ours is left alone, with the reason"

call run "why" q(shelf) "widget" opts
do i = 1 to o.0
  say "     " o.i
end
call check o.0 == 4 & o.1 == "0.1-dev47 failed its required tests (the autobuilder, by name and version)." & o.2 == "0.1-dev46 and 0.1-dev45 have no test evidence." & o.3 == "0.1-dev44 requires a decision because 2 packages claim that version and differ." & o.4~abbrev("0.1-dev43 is the highest verified development version"), "the developer's question gets the developer's answer"

call run "do" q(shelf) opts
call check code == 1, "do is done, and still says what is left"
call check there("current development/widget_v0.1-dev43.zip") & there("last release/widget_v0.1.zip") & there("current development/gadget_v1.9.zip"), "the current one and the last release are easy to find"
call check there("older/widget/widget_v0.1-dev9.zip") & there("older/widget/widget_v0.1-dev10.zip") & there("older/widget/widget_v0.1-dev47.zip"), "older ones, and the one that failed, are put away"
call check there("older/widget/copies/widget_v0.1-dev43 (1).zip"), "a second copy is put away, not deleted"
call check there("widget_v0.1-dev44.zip") & there("widget_v0.1-dev44 (1).zip") & there("widget_v0.1-dev45.zip") & there("widget_v0.1-dev46.zip") & there("gadget_v1.9 (1).zip"), "what is not decided, and what is newer and unverified, stays where it is"
call check there("somebody.zip") & there("thing_v3.zip") & there("customers/widget_v0.1-dev10.zip"), "what is not ours was not touched"
call check sums() == sumsOf(before), "every file is still there, with the same contents"
call check there("RELEASES.index.csv"), "there is an index"

/* next Friday */
after = state()
call run "do" q(shelf) opts
call check state() == after & said("  nothing"), "again: nothing is moved, and no archive is made of the archive"

/* a decision, kept by checksum */
sum = sumOf(shelf"/widget_v0.1-dev44.zip")
call run "true" q(shelf) sum opts
call run "do" q(shelf) opts
call check there("current development/widget_v0.1-dev44.zip") & there("older/widget/not the true one/widget_v0.1-dev44 (1).zip") & there("older/widget/widget_v0.1-dev43.zip"), "the decision is used: dev44 is now the current one"
call run "plan" q(shelf) opts
call check \said("widget 0.1-dev44: these claim"), "and it is not asked again"
call run "why" q(shelf) "widget 0.1-dev44" opts
call check said("You decided on"), "why also says what the person decided, and when"
/* the same name, other contents */
call SysFileDelete shelf"/older/widget/not the true one/widget_v0.1-dev44 (1).zip"
call pack "widget", "0.1-dev44", "older/widget/not the true one/widget_v0.1-dev44 (1).zip", "a third way", ""
call run "plan" q(shelf) opts
call check said("widget 0.1-dev44: these claim the same version and differ"), "the same name with other contents: the decision is asked for again"

/* a project that cannot be finished is put back; the other one goes on */
call SysFileDelete shelf"/older/widget/not the true one/widget_v0.1-dev44 (1).zip"
call pack "alpha_tool", "0.1-dev1", "alpha_tool_v0.1-dev1.zip", "x", "PASS"
call pack "alpha_tool", "0.1-dev2", "alpha_tool_v0.1-dev2.zip", "y", "PASS"
call text shelf"/older/alpha_tool", "a file where a folder is needed"
call pack "beta_tool", "0.1-dev1", "beta_tool_v0.1-dev1.zip", "z", "PASS"
call run "do" q(shelf) opts
call check code == 3 & there("alpha_tool_v0.1-dev1.zip") & there("alpha_tool_v0.1-dev2.zip") & there("current development/beta_tool_v0.1-dev1.zip") & said("alpha_tool: stopped, and put back as it was"), "one project fails and is put back whole; the next one is done"

/* the order of versions */
s = .ReleaseShelf~new(shelf)
call check s~compare("0.1-dev9", "0.1-dev10") < 0 & s~compare("1.0-rc1", "1.0") < 0 & s~compare("0.22-candidate27", "0.22-candidate3") > 0 & s~compare("1.0", "1.0.1") < 0 & s~compare("0.1-dev9.2", "0.1-dev9") > 0 & s~compare("0.9", "0.10-dev1") < 0, "dev9 is older than dev10, and a candidate is older than its release"
address system "rm -rf" q(out)
say "PASS plan42_jobs releases:" checks "checks"
exit 0

pack: procedure expose out shelf
  use arg project, version, file, content, report
  w = out"/w"
  address system "rm -rf" q(w) "&& mkdir -p" q(w"/"project"_v"version"/reports")
  base = w"/"project"_v"version
  call text base"/integration.json", '{ "package": { "kind": "oorexx", "name": "'project'", "version": "'version'" } }'
  call text base"/main.rex", "say '"content"'"
  if report \== "" then call text base"/reports/test.txt", project version"0a"x || report "all"
  address system "cd" q(w) "&& zip -q -r" q(shelf"/"file) q(project"_v"version)
  return
strange: procedure
  use arg path
  address system "cd /tmp && echo hello > p42hello.txt && zip -q" q(path) "p42hello.txt && rm p42hello.txt"
  return
receipt: procedure expose out
  use arg project, version, status
  call text out"/receipts/"project"-"version".json", '{ "artifact_path": "x/abc.zip", "package": { "kind": "oorexx", "name": "'project'", "version": "'version'" }, "status": "'status'" }'
  return
copy: procedure expose shelf
  use arg from, to
  address system "cp -p" q(shelf"/"from) q(shelf"/"to)
  return
text: procedure
  use arg path, content
  f = .stream~new(path)
  f~open("write replace")
  f~lineOut(content)
  f~close
  return
run: procedure expose root o. code
  parse arg what
  address system "rexx" q(root"/bin/releases.rex") what with output stem o. error stem e.
  code = rc
  return
said: procedure expose o.
  use arg part
  do i = 1 to o.0
    if o.i~pos(part) > 0 then return .true
  end
  return .false
there: procedure expose shelf
  use arg name
  return SysFileExists(shelf"/"name)
state: procedure expose shelf
  address system "cd" q(shelf) "&& find . -type f -not -name 'RELEASES.*' -exec sha256sum {} + | sort -k2" with output stem s.
  t = ""
  do i = 1 to s.0
    t = t || s.i || "0a"x
  end
  return t
sums: procedure expose shelf
  return sumsOf(state())
sumsOf: procedure
  use arg t
  a = .array~new
  do line over t~makeArray
    a~append(line~word(1))
  end
  return a~sort~toString
sumOf: procedure
  use arg path
  address system "sha256sum" q(path) with output stem s.
  return s.1~word(1)~strip("L", "\")
q: procedure
  use arg t
  return "'"t~changeStr("'", "'\''")"'"
check:
  use arg ok, what
  if \ok then do
    say "FAIL" what
    do i = 1 to o.0
      say "   |" o.i
    end
    exit 1
  end
  checks = checks + 1
  say "ok  " what
  return
::requires "ReleaseShelf.cls"
