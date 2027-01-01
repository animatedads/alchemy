/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* intent.cls: Android's intents for ooRexx: one class, .Intent, for both ways.
   Design (Tom Dyer, 31 Dec 2026): "a singular intent object as a requireable
   class.  Have it register and use send(msg) to ooRexx from androidland."

     ::requires "intent.cls"

   OUT: an intent is made, filled and started.
     i = .Intent~new("SEND", , "text/plain")
     i["TEXT"] = "a line"
     i~chooser = "Share with"
     i~start                           -- another app's activity; comes back at once
     back = .Intent~new("PICK", "content://com.android.contacts/contacts")~startForResult
     if back~ok then say back~data     -- waits until the other app is left

   IN: an intent is a pattern, registered with an object and a message name.  When
   an intent that fits it reaches the app, Android's side hands it over and the
   object is sent the message with the arrived intent:
     .Intent~new("SEND", , "text/" || "*")~register(self, "onShared")   -- (any text)
     ::method onShared
       use arg intent
       say intent["TEXT"]
   The message is sent while the program takes events: .Android~pump, an ooDialog
   program's own loop, or .Intent~wait(seconds).  An intent that arrives when no
   program has registered is kept (the last one only) and handed to the first
   that does.  .Android~clear forgets the registrations: register after it.
   Which intents reach the app at all is in its manifest, fixed when the app is
   built: VIEW of Rexx files (that starts the script) and SEND of text/plain.

   An intent's parts:
     action   a short name (VIEW, SEND, DIAL, SENDTO, EDIT, PICK, GET_CONTENT, WEB_SEARCH ...:
              "android.intent.action." goes before it) or a full name with a dot in it;
              in a pattern "" fits every action
     data     a URI: https://..., tel:..., mailto:..., geo:..., content://...
     type     a MIME type; in a pattern a star after the slash (text/ and a star) fits every
              kind of text, and "" fits every type (written so here: Rexx comments nest)
     extras   by key, intent[key]: a short name (TEXT, SUBJECT, EMAIL, TITLE ...:
              "android.intent.extra." goes before it) or a full name.  A value is a
              text, or an array of texts; to send another kind the key begins int:,
              long:, double:, boolean: or uri:  (intent["int:count"] = 3)
     chooser  a title: Android asks which app, under this title
     package  only this app (its package name)
     code, ok of an answer: the other app's result code; ok is RESULT_OK (-1)
     file     of an arrived intent: where the app put a copy of the stream that came
              with it (a shared file), or ""
   A file of the program for another app:
     .Intent~shareFile("out/report.pdf", "Send the report", "Site visit 12")
     .Intent~openFile("out/report.pdf")
     i~attach(path [, type])          -- on an intent of your own, as many as you like
   No app for an intent that is started is SYNTAX 98.900; so is a file that cannot be read.
   Not made: broadcasts, notifications, a service.                               */

::requires "android.cls"

::class Intent public

::attribute action
::attribute data
::attribute type
::attribute chooser
::attribute package
::attribute code
::attribute extras get

::method init
  expose action data type chooser package code extras
  use strict arg action = "", data = "", type = ""
  chooser = ""; package = ""; code = ""
  extras = .directory~new

::method module_version
  return "0.1-dev64"
::method module_lastChanged
  return "2027-01-01"

/* a key as Android has it: a short name gets Android's prefix; a kind before a colon stays */
::method key class
  use strict arg key
  kind = ""
  name = key
  if key~pos(":") > 0 then do
    parse var key before ":" after
    if .set~of("int", "long", "double", "boolean", "uri", "uris")~hasIndex(before~lower) then do
      kind = before~lower || ":"
      name = after
    end
  end
  if name~pos(".") == 0 then name = "android.intent.extra." || name~upper
  return kind || name

::method "[]="
  expose extras
  use strict arg value, key
  extras[self~class~key(key)] = value
::method "[]"
  expose extras
  use strict arg key
  value = extras[self~class~key(key)]
  if value == .nil then return ""
  return value
/* the same, for a chain: .Intent~new("SEND")~~extra("TEXT", "a line")~start */
::method extra
  use strict arg key, value
  self[key] = value
  return self

::method ok
  expose code
  return code == "-1"

::method file
  return self["org.oorexx.FILE"]

::method fullAction private
  expose action
  if action == "" | action~pos(".") > 0 then return action
  return "android.intent.action." || action~upper

/* the extras as the app takes them: "kind key value", apart by 1C */
::method packed private
  expose extras
  out = ""
  do key over extras~allIndexes~sort
    value = extras[key]
    kind = "s"
    name = key
    if key~pos(":") > 0 then do
      parse var key before ":" after
      found = "int i long l double d boolean b uri u uris v"~wordPos(before)
      if found > 0 then do
        kind = "int i long l double d boolean b uri u uris v"~word(found + 1)
        name = after
      end
    end
    if value~isA(.array) then do
      if kind \== "v" then kind = "a"
      value = value~makeString("L", "09"x)
    end
    if out \== "" then out = out || "1C"x
    out = out || kind name value
  end
  return out

/* A file of this program goes with the intent.  The other app gets a copy, made now, and may
   read that and nothing else.  TYPE is what Android knows by the file's name, if not given.
   A VIEW or EDIT is of one file; a SEND takes as many as are attached. */
::method attach unguarded
  expose action data type
  use strict arg path, kind = ""
  path = .File~new(path)~absolutePath
  parse value .Android~ask("file.hand", path) with uri "09"x known "09"x .
  if kind == "" then kind = known
  if type == "" then type = kind
  else if \type~caselessEquals(kind) then type = "*/" || "*"
  if "VIEW EDIT"~wordPos(action~upper) > 0 then do
    data = uri
    return self
  end
  one = self["uri:STREAM"]
  many = self["uris:STREAM"]
  if one == "" & many == "" then do
    self["uri:STREAM"] = uri
    return self
  end
  if many == "" then do
    many = .array~of(one)
    self~extras~remove(self~class~key("uri:STREAM"))
  end
  many~append(uri)
  self["uris:STREAM"] = many
  if action~upper == "SEND" then action = "SEND_MULTIPLE"
  return self

/* another app's activity for this intent; comes back at once */
::method start unguarded
  expose data type chooser package
  .Android~ask("device.intent", "", self~fullAction, data, type, self~packed, chooser, package)
  return self

/* the same, and waits until the other app is left: the answer is an intent (ok, code, data, extras) */
::method startForResult unguarded
  expose data type chooser package
  token = .Android~newToken
  .Android~ask("device.intent", token, self~fullAction, data, type, self~packed, chooser, package)
  lines = .Android~waitForRoot("activity", token)~makeArray("0A"x)
  answer = .Intent~new(self~fullAction)
  if lines~items > 0 then answer~code = lines[1]~strip
  if lines~items > 1 then answer~data = lines[2]
  do i = 3 to lines~items
    parse value lines[i] with key "=" value
    answer~extras[key] = value
  end
  return answer

/* ---- in: this intent as a pattern ------------------------------------------- */

/* When an intent that fits this one reaches the app, TARGET is sent MESSAGE with it. */
::method register
  use strict arg target, message
  self~class~enrol(self, target, message)
  return self
::method unregister
  self~class~strike(self)
  return self

/* does an arrived intent fit this pattern? */
::method fits
  expose type
  use strict arg arrived
  mine = self~fullAction
  if mine \== "" & mine \== arrived~action then return .false
  if type == "" | type == "*/*" then return .true
  if type~right(2) == "/*" then return arrived~type~left(type~length - 1)~caselessEquals(type~left(type~length - 1))
  return arrived~type~caselessEquals(type)

/* ---- the class: what is registered, and Android's side handing intents over ---- */

::method activate class             -- (the class is made: nothing is registered)
  expose patterns latest
  patterns = .array~new
  latest = .nil

::method enrol class
  expose patterns
  use strict arg pattern, target, message
  patterns~append(.array~of(pattern, target, message))
  .Android~onRoot("intent", self, "arrived")
  .Android~post("device.intents", 1)~flush    -- (the app hands over what arrives, and what waited)
::method strike class
  expose patterns
  use strict arg pattern
  kept = .array~new
  do row over patterns
    if row[1] \== pattern then kept~append(row)
  end
  patterns = kept
  if patterns~items == 0 then .Android~post("device.intents", 0)

/* Android's side: an intent has reached the app.  Its parts are apart by 1C: action,
   data, type, then each extra as key=value.  Every pattern it fits gets its message. */
::method arrived class unguarded
  expose patterns latest
  use arg , record
  parts = record~makeArray("1C"x)
  intent = .Intent~new
  if parts~items > 0 then intent~action = parts[1]
  if parts~items > 1 then intent~data = parts[2]
  if parts~items > 2 then intent~type = parts[3]
  do i = 4 to parts~items
    parse value parts[i] with key "=" value
    intent~extras[key] = value
  end
  latest = intent
  do row over patterns~copy
    if row[1]~fits(intent) then row[2]~send(row[3], intent)
  end

/* Takes the program's events until an intent has arrived, and answers it; .nil when
   SECONDS have gone by (0: waits without end).  For a program with no loop of its own. */
::method wait class unguarded
  expose latest
  use strict arg seconds = 0
  latest = .nil
  waited = 0
  do forever
    event = .Android~nextEvent(0.25)
    if event \== .nil then event~dispatch
    else waited = waited + 0.25
    if latest \== .nil then return latest
    if seconds > 0 & waited >= seconds then return .nil
  end

/* the five most used: a file shared or opened in another app; a page or a URI opened, a text shared,
   a number put into the dialler */
::method shareFile class
  use strict arg path, title = "Share", subject = "", text = ""
  intent = self~new("SEND")~attach(path)
  if subject \== "" then intent["SUBJECT"] = subject
  if text \== "" then intent["TEXT"] = text
  intent~chooser = title
  return intent~start
::method openFile class
  use strict arg path
  return self~new("VIEW")~attach(path)~start
::method open class
  use strict arg uri, type = ""
  return self~new("VIEW", uri, type)~start
::method share class
  use strict arg text, subject = "", title = "Share"
  intent = self~new("SEND", , "text/plain")
  intent["TEXT"] = text
  if subject \== "" then intent["SUBJECT"] = subject
  intent~chooser = title
  return intent~start
::method dial class
  use strict arg number
  return self~new("DIAL", "tel:" || number~space(0))~start
