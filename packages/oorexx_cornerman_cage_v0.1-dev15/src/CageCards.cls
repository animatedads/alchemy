/* CageCards.cls - the palette: what may be placed, read from files NAME.card.  A package brings its own machine with one such file.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.  README.md has the format. */
::requires "CageCore.cls"
::class CageCards public
::method init                              /* folders, separated by colons; the first that has a kind wins */
  expose cards order; use strict arg folders; cards = .directory~new; order = .array~new
  do d over folders~makeArray(":"); if d == "" then iterate; call SysFileTree d"/*.card", "F.", "FO"; do i = 1 to F.0; self~add(F.i); end; end
::method add private
  expose cards order; use strict arg file; c = .CageCard~new; t = cageRead(file); if t == .nil then return
  do l over t~makeArray("0A"x); l = l~strip; if l \== "" & l~left(1) \== "#" then c~take(l~word(1)~lower, l~subword(2)); end
  if c~kind~datatype("A") | c~kind~translate("", "0123456789")~space(0)~datatype("A") then if \cards~hasIndex(c~kind) then do; cards[c~kind] = c; order~append(c); end
::method all; expose order; return order~sortWith(.CageRank~new)
::method of; expose cards; use strict arg kind; return cards[kind~lower]
::class CageRank mixinclass Comparator
::method compare; use strict arg a, z; return sign(a~rank - z~rank) * 2 + a~kind~compareTo(z~kind)
::class CageCard public
::attribute kind get; ::attribute rank get; ::attribute title get; ::attribute group get; ::attribute icon get; ::attribute console get; ::attribute uses get; ::attribute base get; ::attribute first get; ::attribute pair get; ::attribute note get; ::attribute reason get; ::attribute long get; ::attribute choices get; ::attribute tries get; ::attribute users get
::method init; expose kind rank title group icon console uses base first pair note reason long choices tries users; kind = ""; rank = 99; title = ""; group = "Other"; icon = "server"; console = "none"; uses = ""; base = "BOX"; first = ""; pair = ""; note = ""; reason = ""; long = 12; choices = .array~new; tries = .array~new; users = ""
::method take
  expose kind rank title group icon console uses base first pair note reason long choices tries users; use strict arg w, v
  select case w
    when "kind" then kind = v~lower; when "title" then title = v; when "rank" then if v~datatype("W") then rank = v; else nop; when "group" then group = v; when "icon" then icon = v~lower; when "console" then console = v~lower; when "uses" then uses = v; when "base" then base = v~upper; when "first" then first = v; when "pair" then pair = v; when "users" then users = v; when "note" then note = v
    when "ready" then if v~word(1)~lower~strip("T", ":") == "no" then reason = v~subword(2); when "long" then long = v
    when "words" then do; p = v~lastPos("="); if p = 0 then choices~append(.array~of(v, v)); else choices~append(.array~of(v~left(p - 1)~strip, v~substr(p + 1)~strip)); end
    when "try" then tries~append(v)
    otherwise nop
  end
::method standard; expose choices; if choices~items = 0 then return ""; return choices[1][1]
::method about                             /* for the page and for an LLM */
  expose kind title group icon console pair note reason choices tries users
  d = .directory~new; d["kind"] = kind; d["title"] = title; d["group"] = group; d["icon"] = icon; d["console"] = console; d["pair"] = pair; d["users"] = users; d["note"] = note; d["ready"] = .CageYes~new(reason == ""); d["reason"] = reason; d["try"] = tries
  o = .array~new; do c over choices; e = .directory~new; e["words"] = c[1]; e["label"] = c[2]; o~append(e); end; d["choices"] = o; return d
