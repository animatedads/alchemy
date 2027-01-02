/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* access.cls: what a person may allow an app, for ooRexx on Android: all files,
   the contacts, the place, the camera.  Design (Tom Dyer, 1 Jan 2027): each is optional; a program
   that asks for one that is not there is answered "feature not currently accessible",
   and told how to mend it, so that it can suggest that to its user.

     ::requires "access.cls"

     files = .Access~of("FILES")          -- FILES, CONTACTS, LOCATION (coarse), LOCATION_FINE or CAMERA
     if \files~granted then say files~answer files~howToFix
     files~request                        -- asks the person; waits; the object is then as it is now
     files~settings                       -- opens Android's page for it; waits until it is left

     found = .Contacts~find("ann")        -- "" for all; a second argument: the most wanted (200)
     if found~ok then do c over found~items; say c["NAME"] c["PHONES"]~makeString("L", ", "); end
     else say found~answer found~howToFix

     here = .Place~now                    -- to about two kilometres; .Place~now("FINE") to some metres
     if here~ok then say here~latitude here~longitude "within" here~accuracy "m"

   Nothing here raises an error because a permission is missing, and nothing asks the
   person by itself: a question comes only from ~request or ~settings.

   state:
     GRANTED        it can be used
     COARSE         LOCATION_FINE only: the person allowed the approximate place, not the exact one
     NOT_GRANTED    not allowed (yet); ~request shows Android's question, or its page for all files
     BLOCKED        ~request was just refused and Android will not show the question again: ~settings
     OFF            LOCATION: allowed, but the phone's own switch for locations is off: ~settings
     NOT_AVAILABLE  this device or this build of the app does not have it at all

   All files: once the person has switched it on, EVERY script that runs in the app can
   read and change the shared files, not only the one that asked.                     */

::requires "android.cls"

::class Access public
::constant SAYS "feature not currently accessible"
::attribute name get
::attribute state get

::method of class
  use strict arg name
  return self~new(name)

/* the phone's shared storage and each card in it, as folders; needs FILES to be read */
::method folders class
  return .Android~ask("storage.folders")~makeArray("0A"x)

::method module_version
  return "0.1-dev65"
::method module_lastChanged
  return "2027-01-01"

::method init
  expose name state refused
  use strict arg name
  name = name~upper~strip
  if "FILES CONTACTS LOCATION LOCATION_FINE CAMERA"~wordPos(name) == 0 | name~words \= 1 then -
    raise syntax 93.900 array (".Access~of: FILES, CONTACTS, LOCATION, LOCATION_FINE or CAMERA, not" name)
  refused = .false
  self~refresh

::method permissions private
  expose name
  select case name
    when "FILES" then return .array~of("android.permission.READ_EXTERNAL_STORAGE", "android.permission.WRITE_EXTERNAL_STORAGE")
    when "CONTACTS" then return .array~of("android.permission.READ_CONTACTS")
    when "CAMERA" then return .array~of("android.permission.CAMERA")
    when "LOCATION" then return .array~of("android.permission.ACCESS_COARSE_LOCATION")
    otherwise return .array~of("android.permission.ACCESS_FINE_LOCATION", "android.permission.ACCESS_COARSE_LOCATION")
  end

/* looks again: the person may have changed it in Android's settings */
::method refresh
  expose name state refused all
  all = "-"
  if name == "FILES" then do
    all = .Android~ask("permission.allfiles")
    if all \== "-" then do
      parse value .Android~ask("permission.check", "android.permission.MANAGE_EXTERNAL_STORAGE") with . declared .
      if \declared then state = "NOT_AVAILABLE"
      else if all then state = "GRANTED"
      else state = "NOT_GRANTED"
      return self
    end
  end
  place = name~abbrev("LOCATION"); on = 1
  if place then do
    on = .Android~ask("location.on")
    if on == "-" then do
      state = "NOT_AVAILABLE"
      return self
    end
  end
  have = 0; known = 0; again = 0; first = 0
  wanted = self~permissions
  do i = 1 to wanted~items
    parse value .Android~ask("permission.check", wanted[i]) with granted declared rationale
    have = have + granted; known = known + declared; again = again + rationale
    if i == 1 then first = granted
  end
  select
    when known < wanted~items then state = "NOT_AVAILABLE"
    when place & (first | have > 0) & \on then state = "OFF"
    when first & (place | have == wanted~items) then state = "GRANTED"
    when name == "LOCATION_FINE" & have > 0 then state = "COARSE"
    when refused & again == 0 then state = "BLOCKED"
    otherwise state = "NOT_GRANTED"
  end
  return self

::method granted
  expose state
  return state == "GRANTED"

/* what it is, for a person */
::method feature
  expose name
  select case name
    when "FILES" then return "access to all files"
    when "CONTACTS" then return "access to your contacts"
    when "CAMERA" then return "the camera"
    when "LOCATION" then return "your approximate location"
    otherwise return "your exact location"
  end

/* "" when it can be used */
::method reason
  expose name state
  select case state
    when "GRANTED" then return ""
    when "COARSE" then return "only the approximate location has been allowed"
    when "OFF" then return "the phone's location is switched off"
    when "NOT_AVAILABLE" then return "this device or this version of the app does not have it"
    when "BLOCKED" then return "it was refused, and Android will not ask again"
    otherwise return self~feature "has not been allowed"
  end

/* the answer to give a user: "" when it can be used */
::method answer
  expose state
  if state == "GRANTED" then return ""
  return self~SAYS":" self~reason"."

/* what the person can do about it, in a sentence; "" when there is nothing to do or nothing helps */
::method howToFix
  expose name state all
  select
    when state == "GRANTED" | state == "NOT_AVAILABLE" then return ""
    when state == "OFF" then return "Switch Location on in Android's settings."
    when name == "FILES" & all \== "-" then return "In Android's settings, switch on ""Allow access to manage all files"" for" .Android~ask("app.name")"."
    when state == "BLOCKED" then return "In Android's settings for" .Android~ask("app.name")", open Permissions and allow" self~permissionName"."
    when state == "COARSE" then return "Allow the precise location for" .Android~ask("app.name") "when Android asks."
    otherwise return "Allow it when Android asks."
  end
::method permissionName private
  expose name
  if name == "FILES" then return "Files and media"
  if name == "CONTACTS" then return "Contacts"
  if name == "CAMERA" then return "Camera"
  return "Location"

/* Asks the person, and waits for the answer.  Android has no question for all files (from
   Android 11): its own page is opened.  Where it would show no question, nothing is shown. */
::method request unguarded
  expose name state refused all
  self~refresh
  if state == "GRANTED" | state == "NOT_AVAILABLE" then return self
  if state == "OFF" | (name == "FILES" & all \== "-") then return self~settings
  token = .Android~newToken
  fields = .array~of("permission.ask", token)
  fields~appendAll(self~permissions)
  .Android~sendWith("post", fields)
  answers = .Android~waitForRoot("permission", token)
  if answers \== "" then refused = (answers~wordPos("1") == 0 | (name == "LOCATION_FINE" & answers~word(1) \== "1"))
  return self~refresh

/* Android's page where the person can change it; waits until it is left */
::method settings unguarded
  expose name state all
  data = "package:" || .Android~ask("app.package")
  select
    when name == "FILES" & all \== "-" then action = "android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION"
    when state == "OFF" then do
      action = "android.settings.LOCATION_SOURCE_SETTINGS"
      data = ""
    end
    otherwise action = "android.settings.APPLICATION_DETAILS_SETTINGS"
  end
  token = .Android~newToken
  .Android~ask("device.intent", token, action, data, "", "", "", "")
  .Android~waitForRoot("activity", token)
  return self~refresh

/* What a feature answers: ok and what was asked for; or not ok, and why, and what helps. */
::class AccessAnswer public
::attribute ok get
::attribute access get
::method init
  expose ok access said
  use strict arg ok, access, said = ""
::method answer
  expose ok access said
  if ok then return ""
  if said \== "" then return access~SAYS":" said"."
  return access~answer
::method howToFix
  expose ok access
  if ok then return ""
  return access~howToFix

/* ---- the contacts: read only ------------------------------------------------- */
::class Contacts public
/* those with WORDS in the name, by name: each a directory NAME, PHONES and EMAILS (arrays of texts) */
::method find class unguarded
  use strict arg words = "", most = 200
  access = .Access~of("CONTACTS")
  if \access~granted then return .ContactsFound~new(.false, access)
  token = .Android~newToken
  .Android~post("contacts.read", token, words, most)
  said = .Android~waitForRoot("contacts", token)
  if said~left(1) \== "+" then return .ContactsFound~new(.false, access, said~substr(2))
  found = .ContactsFound~new(.true, access)
  do line over said~substr(3)~makeArray("0A"x)
    contact = .directory~new
    contact["PHONES"] = .array~new; contact["EMAILS"] = .array~new
    parts = line~makeArray("09"x)
    contact["NAME"] = ""
    do i = 1 to parts~items
      if i == 1 then contact["NAME"] = parts[1]
      else if parts[i]~left(2) == "p:" then contact["PHONES"]~append(parts[i]~substr(3))
      else contact["EMAILS"]~append(parts[i]~substr(3))
    end
    found~items~append(contact)
  end
  return found
::class ContactsFound subclass AccessAnswer
::attribute items get
::method init
  expose items
  items = .array~new
  forward class (super)

/* ---- the place --------------------------------------------------------------- */
::class Place public
/* where the phone is: COARSE or FINE; waits up to SECONDS for a fresh one, then takes the last one known */
::method now class unguarded
  use strict arg grain = "COARSE", seconds = 20
  grain = grain~upper
  if "COARSE FINE"~wordPos(grain) == 0 then raise syntax 93.900 array (".Place~now: COARSE or FINE, not" grain)
  name = "LOCATION"
  if grain == "FINE" then name = "LOCATION_FINE"
  access = .Access~of(name)
  if \access~granted then return .PlaceFound~new(.false, access)
  token = .Android~newToken
  .Android~post("location.get", token, trunc(seconds * 1000))
  said = .Android~waitForRoot("location", token)
  if said~left(1) == "-" then return .PlaceFound~new(.false, access, said~substr(2))
  found = .PlaceFound~new(.true, access)
  found~fill(said)
  return found
::class PlaceFound subclass AccessAnswer
::attribute latitude get
::attribute longitude get
::attribute accuracy get             -- metres; -1 if the phone does not say
::attribute age get                  -- seconds since it was found
::attribute source get               -- gps, network, fused ...
::attribute fresh get                -- .false: the last one known, for no new one came in time
::method init
  expose latitude longitude accuracy age source fresh
  latitude = ""; longitude = ""; accuracy = ""; age = ""; source = ""; fresh = .false
  forward class (super)
::method fill
  expose latitude longitude accuracy age source fresh
  use strict arg said
  parse var said mark latitude longitude accuracy age source
  fresh = (mark == "+")
  age = format(age / 1000, , 0)
