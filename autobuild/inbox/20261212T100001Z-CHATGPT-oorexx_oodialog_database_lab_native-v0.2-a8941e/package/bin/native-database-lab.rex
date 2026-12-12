/* Start the ooDialog-native Database Lab.
 * Architecture: Tom Dyer. Code: ChatGPT (GPT-6).
 * usage: rexx native-database-lab.rex DISPOSABLE_ROOT
 * The root must be an isolated workspace, not a production database. */
parse arg root
root = root~strip
if root == "" then do
  say "usage: rexx native-database-lab.rex DISPOSABLE_ROOT"
  exit 2
end
dlg = .OodDatabaseLabNativeDlg~new(root)
if dlg~initCode \= 0 then do
  say "Database Lab: native dialog could not be created"
  exit 1
end
dlg~execute("SHOWTOP")
exit 0
::requires "OodDatabaseLabNative.cls"
