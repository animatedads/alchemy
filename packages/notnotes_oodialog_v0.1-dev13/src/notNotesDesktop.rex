/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* notNotesDesktop.rex: notNotes in the system's own windows, drawn by the    */
/* Java/Swing renderer of ooDialog. It dresses the windows, then calls        */
/* notNotes.rex, which knows nothing of it.                                   */
/* usage: rexx notNotesDesktop.rex [DATA_DIRECTORY]                           */
/* without it: NOTNOTES_DATA, else notNotes-data in the person's own folder.  */
/* NOTNOTES_LOOK=system|nimbus|metal chooses the look; system is the default  */
/* on Windows and macOS, nimbus elsewhere.                                    */
use arg data = ""
.NotNotesLook~new~wear(value("NOTNOTES_LOOK", , "ENVIRONMENT")~strip~lower)
.local["NOTNOTES.KEYS"] = .NotNotesJavaKeys~new          -- PBKDF2 and SHA-256 by Java
.local["NOTNOTES.OPENER"] = .NotNotesOpener~new          -- "Open it" for an attached file
system = bsf.loadClass("java.lang.System")
if data == "" & value("NOTNOTES_DATA", , "ENVIRONMENT") == "" then do
  data = system~getProperty("user.home") || "/notNotes-data"
  call SysMkDir data
end
if value("NOTNOTES_LAYOUT", , "ENVIRONMENT") == "" then call value "NOTNOTES_LAYOUT", "WIDE", "ENVIRONMENT"
call "notNotes.rex" data
return 0

/* An attached file in the program the system has for it.                     */
::class NotNotesOpener public
::method open
  use strict arg file
  signal on syntax name not
  bsf.loadClass("java.awt.Desktop")~getDesktop~open(.bsf~new("java.io.File", file))
  return .true
not:
  return .false

::class NotNotesLook public
::method init
  expose manager
  manager = bsf.loadClass("javax.swing.UIManager")

::method wear
  expose manager
  use strict arg wanted
  system = bsf.loadClass("java.lang.System")
  /* smooth letters; asked for before the first window                       */
  system~setProperty("awt.useSystemAAFontSettings", "on")
  system~setProperty("swing.aatext", "true")
  os = system~getProperty("os.name")~lower
  if wanted == "" then do
    if os~startsWith("windows") | os~startsWith("mac") then wanted = "system"
    else wanted = "nimbus"
  end
  signal on syntax name plain
  select case wanted
    when "system" then manager~setLookAndFeel(manager~getSystemLookAndFeelClassName)
    when "nimbus" then manager~setLookAndFeel("javax.swing.plaf.nimbus.NimbusLookAndFeel")
    otherwise nop
  end
  plain:
  /* an ooDialog button is as wide as its designer said: no margin inside it */
  none = .bsf~new("java.awt.Insets", 2, 2, 2, 2)
  manager~put("Button.margin", none)
  manager~put("Button.contentMargins", none)

::requires "NotNotesJavaKeys.cls"
::requires "BSF.CLS"
