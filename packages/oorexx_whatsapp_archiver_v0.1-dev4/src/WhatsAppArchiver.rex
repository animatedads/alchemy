/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* WhatsAppArchiver.rex: WhatsApp's media moved to the SD card and back, by   */
/* date and time, with an ooDialog front end made for a phone.                */
/* usage: rexx WhatsAppArchiver.rex [SETTINGS_FILE]                           */
/* The settings (the two folders, the kinds of media) are kept in             */
/* SETTINGS_FILE, by default whatsapp_archiver.cfg in the home folder, which  */
/* on Android is the app's own files folder and outlives a new .rxa.          */
use arg settingsFile = ""
settingsFile = settingsFile~strip
if settingsFile == "" then do
  home = value("HOME", , "ENVIRONMENT")
  if home == "" then home = "."
  settingsFile = home || "/whatsapp_archiver.cfg"
end
say "WhatsApp Archiver 0.1-dev4 on ooRexx" .rexxinfo~version "(" || .rexxinfo~platform || ")"
settings = .WaaSettings~new(settingsFile)
if settings~load then say "WhatsApp Archiver: settings read from" settingsFile
else say "WhatsApp Archiver: no settings yet at" settingsFile
if settings~archiveRoot == "" then do
  card = .WaaSettings~findCard
  if card \== "" then do
    settings~archiveRoot = card || "/" || settings~ARCHIVE_NAME
    say "WhatsApp Archiver: SD card found, the archive folder is" settings~archiveRoot
  end
  else say "WhatsApp Archiver: no SD card seen; set the archive folder in Setup."
end
dialog = .WaaMainDialog~new(.WhatsAppArchive~new(settings))
if dialog~initCode \= 0 then do
  say "WhatsApp Archiver: the dialog could not be made, initCode" dialog~initCode
  return 1
end
dialog~execute("SHOWTOP")
say "WhatsApp Archiver: closed."
return 0

::requires "WhatsAppArchiverDialogs.cls"
::requires "WhatsAppArchive.cls"
