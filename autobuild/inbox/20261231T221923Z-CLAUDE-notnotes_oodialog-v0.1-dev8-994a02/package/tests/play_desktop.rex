/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* play_desktop.rex: one screen test in a real desktop window (Java/Swing).   */
/* usage: rexx play_desktop.rex STEPS PROGRAM DATA_DIRECTORY SHOTS LOG   */
/*   PROGRAM  notNotesDesktop.rex, or notNotes.rex                            */
/* The exit code is 0 when every step was played.                             */
use arg stepsFile, program, data, shots, logFile
if arg() = 1 then parse arg stepsFile program data shots logFile .   -- from the command line
log = .stream~new(logFile)
log~open("write replace")
player = .DesktopPlayer~new(stepsFile, shots, log)
call value "NOTNOTES_LAYOUT", player~layout, "ENVIRONMENT"
player~play
call (program) data
call SysSleep 5
log~lineout("PLAYER the program ended before the steps did")
log~close
return 1
::requires "DesktopPlayer.cls"
