/* cornerman.rex -- Cornerman desktop, early draft. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026.
 * rexx cornerman.rex [FOLDER]     normally through start-cornerman.sh, which finds the parts it uses */
parse arg folder
home = value("CORNERMAN_HOME", , "ENVIRONMENT")
if home == "" then do
  base = value("HOME", , "ENVIRONMENT")
  if base == "" then base = value("USERPROFILE", , "ENVIRONMENT")
  home = base || "/.cornerman-desktop"
end
folder = folder~strip~strip("B", '"')
if folder \== "" then if \SysIsFileDirectory(folder) then do; say "There is no folder" folder; exit 2; end
app = .DeskApp~new(home, value("CORNERMAN_TEACH", , "ENVIRONMENT"), folder)
if app~initCode \= 0 then do; say "The window could not be made."; exit 1; end
app~execute("SHOWTOP")
exit 0
::requires "DeskApp.cls"
