/* WordList.cls -- the user's own dictionary and terms.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22.
 *  This package holds no dictionary. The ASD-STE100 dictionary belongs to ASD:
 *  its copyright statement allows reproduction only to the groups it lists, or
 *  with ASD's written authority, so read that statement before you enter any
 *  of it here. A list of your own is written like this, one a line:
 *    yes|word|part of speech      may be used
 *    no|word|part of speech|use   may not; use this instead
 *    term|word                    a technical noun or verb of the user's field
 */
::class WordList public
::constant module_version "0.2"
::constant module_lastChanged "2026-12-23"
::attribute items get

::method init
  expose ok bad items w
  use strict arg file
  ok = .stringTable~new; bad = .stringTable~new; items = 0; w = .EnglishWords~shared
  s = .stream~new(file)
  if s~open("read") \== "READY:" then raise syntax 93.900 array("the word list cannot be read:" file)
  do line over s~arrayIn
    if line~strip == "" | line~left(1) == "#" then iterate
    parse lower var line kind "|" x "|" pos "|" use
    x = x~strip; items = items + 1
    select
      when kind == "yes" | kind == "term" then do p over x~makeArray(" "); ok[p] = 1; end
      when kind == "no" then bad[x] = use~strip
      otherwise raise syntax 93.900 array("a line of the word list is not yes, no or term:" line)
    end
  end
  s~close

/* "" when the word may stand; else what to say after it */
::method look
  expose ok bad w
  use strict arg x
  if ok~hasIndex(x) then return ""
  b = w~verb(x)
  if b \== "" & ok~hasIndex(b) & w~form(x) \== "ing" then return ""
  do e over .array~of("s", "es", "'s"); if x~right(e~length) == e then if ok~hasIndex(x~left(x~length - e~length)) then return ""; end
  if bad~hasIndex(x) then return ": use" bad[x]
  if b \== "" then if bad~hasIndex(b) then return ": use" bad[b]
  return ": not in the word list"

::requires "EnglishWords.cls"
