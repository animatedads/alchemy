/* RulesReceipt.cls -- the receipt of a decision and the state of a process that
 *  waits. The customer keeps them. The library keeps one key, with which they
 *  are sealed (HMAC-SHA-512), and nothing about the decision itself.
 *  Whoever can read the library can make a seal: the seal shows that a text came
 *  from here unchanged, to the customer and to us. It is not a signature for others.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesBook.cls"

::class RulesReceipt public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-23"
/* the customer's key, made at the first use */
::method key class
  use strict arg book
  k = book~load("Y|seal"); if k \== .nil then return k["key"]
  h = self~chance(32); d = .directory~new; d["key"] = h; d["made"] = book~now
  if \book~save("Y|seal", d) then raise syntax 88.900 array("the seal key could not be written")
  return h
/* bytes of chance from the operating system, in hex */
::method chance class
  use strict arg n
  s = .stream~new("/dev/urandom")   /* its open says ERROR:2, and reading works: the length is what counts */
  b = s~charIn( , n); s~close
  if b~length \= n | b == copies("00"x, n) then raise syntax 88.900 array("this system gives no random bytes")
  return b~c2x~lower
::method tag class private
  use strict arg book, what, d
  x = d~copy; x~remove("seal"); return .HMACSHA512~digest(self~key(book), what || "0A"x || .RulesSay~json(x))
::method seal class
  use strict arg book, what, d
  d["seal"] = self~tag(book, what, d); return d
/* text to the sealed thing, or an error */
::method open class
  use strict arg book, what, text, most = 262144
  if text~length > most then return .RulesBook~failed("INVALID_ARGUMENT", "the" what "is too long")
  d = .RulesSay~read(text); if \d~isA(.Directory) then return .RulesBook~failed("INVALID_ARGUMENT", "the" what "is not the JSON that was given")
  if d["seal"] == .nil then return .RulesBook~failed("INVALID_ARGUMENT", "the" what "has no seal")
  mine = self~tag(book, what, d); if mine \== d["seal"]~string then return .RulesBook~failed("INVALID_ARGUMENT", "the" what "was changed, or is not from this library")
  return d
