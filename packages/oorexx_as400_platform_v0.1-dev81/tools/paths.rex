/* paths.rex - says what a tester must set before the first command.
   Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.

   It reads integration.json of this package (the list that Autobuild itself uses) and writes three lines for a
   shell: REXX_PATH, ESTATE_PACKAGES and LD_LIBRARY_PATH.  It needs nothing but ooRexx: no path has to be set to
   run it.  os4env.sh in the package folder runs it.

       rexx tools/paths.rex              the three export lines
       rexx tools/paths.rex cmd          the same three for Windows cmd.exe (os4env.cmd runs it; not tried on Windows)
       rexx tools/paths.rex check        the folders, one a line, each with "ok" or "MISSING"; exit 1 if one is missing
*/
parse arg what .
parse source . . me
tools = filespec("L", me)
if tools == "" then tools = "./"
package = qualify(tools || "..")
repo = qualify(package || "/../..")
file = package || "/integration.json"
s = .stream~new(file)
if s~open("read") \== "READY:" then do; say "paths.rex: cannot read" file; exit 2; end
text = s~charIn(1, s~chars); s~close
p = text~pos('"rexx_path"')
if p = 0 then do; say "paths.rex: no rexx_path in" file; exit 2; end
p = text~pos('"entries"', p)
open = text~pos("[", p); close = text~pos("]", open)
list = text~substr(open + 1, close - open - 1)
folders = .array~new
do while list~pos('"') > 0
  parse var list '"' one '"' list
  one = one~changeStr("${PACKAGE_ROOT}", package)~changeStr("${REPO_ROOT}", repo)
  folders~append(one)
end
if what~upper == "CHECK" then do
  missing = 0
  do f over folders
    if SysIsFileDirectory(f) then say "ok      " f
    else do; say "MISSING " f; missing += 1; end
  end
  say folders~items "folders," missing "missing"
  exit missing > 0
end
if what~upper == "CMD" then do
  w = .array~new
  do f over folders; w~append(f~changeStr("/", "\")); end
  say 'set "REXX_PATH=' || w~makeString("L", ";") || '"'
  say 'set "ESTATE_PACKAGES=' || repo~changeStr("/", "\") || '\packages"'
  say 'set "PATH=' || repo~changeStr("/", "\") || '\packages\oorexx_foreign_runtime_v0.22.6\build;%PATH%"'
  exit 0
end
say 'export REXX_PATH="' || folders~makeString("L", ":") || '"'
say 'export ESTATE_PACKAGES="' || repo || '/packages"'
say 'export LD_LIBRARY_PATH="' || repo || '/packages/oorexx_foreign_runtime_v0.22.6/build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"'
exit 0
