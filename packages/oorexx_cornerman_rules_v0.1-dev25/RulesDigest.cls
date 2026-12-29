/* RulesDigest.cls -- SHA-256 by OpenSSL, or an error. Crypto's own class works
 *  without a provider too, about a thousand times slower, and says nothing. Here
 *  that way is closed: each road to it goes through _resetNative.
 *  Tom Dyer's circular of 9 December 2026: crypto goes through Foreign Runtime.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "crypto.cls"

::class RulesDigest subclass SHA256 public
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-29"
::method of class
  use strict arg text
  return self~new(text)~digest~lower
::method _resetNative private
  raise syntax 88.900 array('SHA-256 needs OpenSSL through Foreign Runtime, and it is not there. Inside Cornerman the core installs it; a program outside needs ::requires "RulesCrypto.cls"')
