#!/usr/bin/env rexx
/* screen_check.rex -- give a derived display file to the Screen Designer's own
   reader (oorexx_screen_designer, plugins/screens) and say what it says.

     rexx bin/screen_check.rex FILE.dspf [picture]

   The Screen Designer's checker is a stricter referee than a run: AlchemyOS4
   shows a screen whose label runs into its field, and the checker refuses it.
   With "picture" the record is drawn as the designer sees it.
   REXX_PATH must reach Dspf5250Target.cls and what it needs.
   Return code 0 when there is no ERROR, 1 when there is.

   Architecture: Tom Dyer.  Screen Designer: Claude (Opus 5.6).
   This tool: Claude (Fable 5.2), 30 Dec 2026. */
parse arg file mode .
if file == "" | \SysFileExists(file) then do
  say "usage: rexx screen_check.rex FILE.dspf [picture]"
  exit 2
end
s = .stream~new(file)
lines = s~arrayIn
s~close
name = filespec("N", file)
parse var name name "." .
target = .Dspf5250Target~new
screen = target~read(name~upper, lines)
errors = 0
fields = 0
do record over screen~records
  fields = fields + record~fields~items
end
do problem over target~problems(screen)
  if problem~severity == "ERROR" then do
    errors = errors + 1
    say "ERROR" problem~string
  end
end
if mode == "picture" then do record over screen~records
  do line over target~picture(screen, record)
    say "|" || line~string || "|"
  end
end
if errors == 0 then say "PASS Screen Designer reads" name":" screen~records~items "record," fields "entries, no error"
else say "FAIL Screen Designer:" errors "errors in" name
exit (errors > 0)

::requires "Dspf5250Target.cls"
