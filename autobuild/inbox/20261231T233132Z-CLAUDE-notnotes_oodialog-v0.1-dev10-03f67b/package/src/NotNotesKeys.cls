/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesKeys.cls: the hashing notNotes uses, behind one object, so that a  */
/* device's own fast service can take the place of the ooRexx one.  Its       */
/* messages: method, rounds, derive, sha256, random, isStrong.                */

/* The one in use: what a starter put at .local["NOTNOTES.KEYS"], else plain. */
::class NotNotesKeys public
::method best class
  given = .local~at("NOTNOTES.KEYS")
  if given == .nil then return .NotNotesPlainKeys~new
  return given
::method module_version class
  return "0.1-dev10"
::method module_lastChanged class
  return "2026-12-31"

/* In ooRexx alone.  Slow, so the rounds are few and a copied password file   */
/* can be guessed at: isStrong says so and the screens show it.               */
::class NotNotesPlainKeys public
::method method
  return "SALTED-SHA256"
::method rounds
  return 10
::method isStrong
  return .false
::method derive                      -- 64 hexadecimal digits
  use strict arg password, salt, rounds
  value = .SHA256~new(salt || ":" || password)~digest
  do rounds - 1
    value = .SHA256~new(salt || ":" || value || ":" || password)~digest
  end
  return value
::method sha256
  use strict arg text
  return .SHA256~new(text)~digest
::method random                      -- bytes as hexadecimal digits; "" when there are none
  use strict arg bytes
  signal on notReady name nothing
  source = .stream~new("/dev/urandom")
  given = source~charIn( , bytes)
  source~close
  if given~length == bytes then return given~c2x
nothing:
  return ""
::method module_version
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::requires "crypto.cls"
