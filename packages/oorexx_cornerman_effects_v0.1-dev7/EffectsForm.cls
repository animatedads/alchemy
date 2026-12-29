/* EffectsForm.cls -- reads one question. Every name and every word is checked against a list: the models pass over a word that they do not know
 *  in silence, and "nothing found" would then look like "all is well". What is wrong is collected with its place.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
::options digits 20
::requires "json.cls"
::class EffectsForm public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-28"
::constant tokenChars "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-"
::attribute wrong get
::method init
  expose wrong
  wrong = .array~new
::method bad
  expose wrong
  use strict arg at, why, words = ""
  if wrong~items >= 20 then return .nil
  d = .directory~new; d["field"] = at; d["problem"] = why; if words \== "" then d["use"] = words~makeArray(" "); wrong~append(d); return .nil
::method ok
  expose wrong
  return wrong~items = 0
/* an object with these names and no others */
::method names
  use strict arg o, at, allowed
  if \o~isA(.Directory) then do; x = self~bad(at, "must be an object { }"); return .false; end
  do k over o~allIndexes~sort; if wordpos(k, allowed) = 0 | k~words \= 1 then x = self~bad(self~join(at, k~left(min(40, k~length))), "there is no such field here", allowed); end
  return .true
::method join
  use strict arg at, name
  if at == "" then return name; return at"."name
::method absent
  use strict arg o, name
  return o[name] == .nil
::method flag
  use strict arg o, at, name, need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed: true or false"); return ""; end
  if \v~isA(.JSONBoolean) then do; x = self~bad(self~join(at, name), "must be true or false"); return ""; end
  return v~string
::method isNumber class
  use strict arg v
  if v~class \== .String then return .false; return v~datatype("N")
::method number
  use strict arg o, at, name, lo, hi, default = "", whole = .false
  v = o[name]; if v == .nil then return default
  if \self~class~isNumber(v) then do; x = self~bad(self~join(at, name), "must be a number"); return default; end
  if v < lo | v > hi | (whole & \v~datatype("W")) then do; w = ""; if whole then w = "whole "; x = self~bad(self~join(at, name), "must be a" w"number from" lo "to" hi); return default; end
  return v / 1
/* one of a list of words, exactly as written */
::method word
  use strict arg o, at, name, words, default = "", need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed", words); return default; end
  return self~oneOf(v, self~join(at, name), words, default)
::method oneOf
  use strict arg v, at, words, default = ""
  if v~isA(.String) then if v~string~words = 1 then if wordpos(v~string, words) > 0 then return v~string
  x = self~bad(at, "is not one of the words that count here", words); return default
/* a code of the caller's own: no spaces and no @, so that no sentence and no address of a person gets in */
::method code
  use strict arg o, at, name, default = "", need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed"); return default; end
  return self~codeOf(v, self~join(at, name), default)
::method codeOf
  use strict arg v, at, default = ""
  if v~isA(.String) then do; t = v~string; if t \== "" & t~length <= 64 & t~verify(self~tokenChars) = 0 then return t; end
  x = self~bad(at, "must be a code of 1 to 64 letters A to Z, digits, _ . or -, not text about a person"); return default
/* words of the caller's own rules: a title, a clause, a reason */
::method text
  use strict arg o, at, name, max, default = "", need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed"); return default; end
  if v~isA(.String) then do; t = v~string~strip; if t \== "" & t~length <= max & t~verify(xrange("00"x, "1F"x), "M") = 0 then return t; end
  x = self~bad(self~join(at, name), "must be text on one line, 1 to" max "bytes"); return default
::method list
  use strict arg o, at, name, max, need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed: a list [ ]"); return .array~new; end
  if \v~isA(.Array) then do; x = self~bad(self~join(at, name), "must be a list [ ]"); return .array~new; end
  if v~items > max | (need & v~items = 0) then do; x = self~bad(self~join(at, name), "must have 1 to" max "entries"); return .array~new; end
  a = .array~new; do i = 1 to v~items; a[i] = v[i]; end; return a
::method codes
  use strict arg o, at, name, max, need = .false
  a = .array~new; v = self~list(o, at, name, max, need)
  do i = 1 to v~items; c = self~codeOf(v[i], self~join(at, name)"["i"]"); if c \== "" then a~append(c~upper); end; return a
::method words
  use strict arg o, at, name, words
  a = .array~new; v = self~list(o, at, name, 20); do i = 1 to v~items; c = self~oneOf(v[i], self~join(at, name)"["i"]", words); if c \== "" then a~append(c); end; return a
/* ids that must differ */
::method fresh
  use strict arg seen, id, at
  if id == "" then return .false; if seen~hasIndex(id~upper) then x = self~bad(at, "is there twice:" id); seen[id~upper] = .true; return .true
::method day
  use strict arg o, at, name, default = "", need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed: a day such as 2026-12-28"); return default; end
  if v~isA(.String) then if self~class~goodDay(v~string) then return v~string
  x = self~bad(self~join(at, name), "must be a day such as 2026-12-28"); return default
::method goodDay class
  use strict arg t
  if t~length \= 10 | t~translate("", "0123456789", "9") \== "9999-99-99" then return .false
  signal on syntax name no; if t~left(4) < 1900 then return .false; x = .DateTime~new(t~left(4), t~substr(6, 2), t~right(2)); return .true
no: return .false
/* a moment in UTC. now is a text of this form as well */
::method moment
  use strict arg o, at, name, now = "", need = .false
  v = o[name]; if v == .nil then do; if need then x = self~bad(self~join(at, name), "is needed: a moment such as 2026-12-28T21:00:00Z"); if now == "" then return .nil; return self~class~momentOf(now); end
  if v~isA(.String) then do; m = self~class~momentOf(v~string); if m \== .nil then return m; end
  x = self~bad(self~join(at, name), "must be a moment in UTC such as 2026-12-28T21:00:00Z"); if now == "" then return .nil; return self~class~momentOf(now)
::method momentOf class
  use strict arg t
  if t~length \= 20 | t~translate("", "0123456789", "9") \== "9999-99-99T99:99:99Z" then return .nil
  if \self~goodDay(t~left(10)) then return .nil
  signal on syntax name no; return .DateTime~new(t~left(4), t~substr(6, 2), t~substr(9, 2), t~substr(12, 2), t~substr(15, 2), t~substr(18, 2), 0, 0)
no: return .nil
