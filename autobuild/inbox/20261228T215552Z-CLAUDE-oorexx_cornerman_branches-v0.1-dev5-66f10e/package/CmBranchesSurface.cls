/* CmBranchesSurface.cls -- explored thought branches as a Cornerman plugin (sealed PB01-PB10, REQ-00015389).
 * Each tool is a PROTECTED method; the core has checked sign-in, role, scope and the arguments. A book is kept as the lines of
 * its journal, one store entry for each book, under the account that made it. All rules are in BranchBook.cls.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "CornermanPlugins.cls"
::requires "BranchBook.cls"

::class CmBranchesSurface public subclass CmPluginSurface
::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-28"

/* ---- for other plugins in this core (BE01-BE09, REQ-00016023). The core gives C: this plugin's own context for the caller's account ---- */
::method BOOKOUT class                   -- branches.book@1: book. The book as it stands, or .nil. It writes nothing
  use strict arg c, args
  b = .CmBranchShelf~book(c, self~text(args, "book"))
  if b~isA(.string) then do
    if b~word(1) == "NOT_FOUND" then return .WireUIResult~success(.nil, "OK")
    return .WireUIResult~failure(b~word(1), b~subWord(2))
  end
  d = .directory~new; d["IDEA"] = b~idea; d["LINES"] = b~lines; d["CHOSEN"] = b~chosen; d["STALE"] = b~stale; d["STATE"] = b~state
  return .WireUIResult~success(d, "OK")
::method FAILEDIN class                  -- branches.failed@1: book step basis text source expect, and by
  use strict arg c, args
  id = self~text(args, "book"); step = self~text(args, "step")~strip; text = self~text(args, "text"); source = self~text(args, "source"); expect = self~text(args, "expect")
  b = .CmBranchShelf~book(c, id); if b~isA(.string) then return .WireUIResult~failure(b~word(1), b~subWord(2))
  if step~words \= 1 then return .WireUIResult~failure("INVALID_ARGUMENT", "say on which one step it stands")
  was = b~told(step, text, source)                                     -- a pass that runs again (BE05)
  if was \== "" then return self~noted(b, "EXISTS", was, was "was noted before.")
  own = b~textOf(step); if own == .nil then return .WireUIResult~failure("NOT_FOUND", "there is no" step "in" id)
  if expect \== "" then if \b~same(own, expect) then return .WireUIResult~failure("CONFLICT", step "is another step in" id || ". Nothing was noted")       -- (BE06)
  who = self~text(args, "by"); if who~strip == "" then who = "a task"
  r = b~do(who, "BLOCK", .array~of(step, text, self~text(args, "basis"), source))
  if r["CODE"] == "EXISTS" then return self~noted(b, "EXISTS", r["ID"], r["SAYS"])
  if r["CODE"] \== "OK" then do
    code = "CONFLICT"; if wordPos(r["CODE"], "INVALID TOO_LONG") > 0 then code = "INVALID_ARGUMENT"; if r["CODE"] == "NOT_FOUND" then code = "NOT_FOUND"
    return .WireUIResult~failure(code, r["SAYS"])
  end
  if \.CmBranchShelf~write(c, id, b) then return .WireUIResult~failure("INTERNAL", "it could not be written; nothing was changed")
  x = c~meter("branches.entries", 1)
  return self~noted(b, "OK", r["ID"], r["SAYS"])
::method noted class private
  use strict arg b, code, id, says
  d = .directory~new; d["CODE"] = code; d["ID"] = id; d["SAYS"] = says; d["STATE"] = b~state
  return .WireUIResult~success(d, "OK")
::method text class private
  use strict arg args, name
  if \args~isA(.directory) then return ""
  v = args[name]; if v == .nil then return ""
  return v~string

::method toolStart protected
  v = arg(1, "A"); c = self~context(v); a = self~given("branches.start", v)
  all = self~books(c); idea = a["idea"]~translate(" ", xrange("00"x, "1f"x))~strip
  if idea == "" | idea~length > 300 then return self~failed("INVALID_ARGUMENT", "the idea needs 1 to 300 characters")
  do x over all
    if x["BOOK"] == .nil then iterate
    if x["BOOK"]~idea~caselessEquals(idea) then do
      d = self~about(x["ID"], x["BOOK"]); d["existed"] = .CmJsonBool~true; d["says"] = "You have a book for that idea:" x["ID"] || "."
      return self~ok(d)
    end
  end
  if all~items >= 20 then return self~failed("CONFLICT", "an account keeps at most 20 books. Forget one that is done")
  s = c~store("books"); n = s~get(c~account || "|#"); if n == .nil then n = 0; n = n + 1
  if \s~put(c~account || "|#", n) then return self~failed("INTERNAL", "it could not be written")
  id = "T" || n; b = .BranchBook~new(idea, .CmBranchClock~new(c)); b~most = 150
  if \self~write(c, id, b) then return self~failed("INTERNAL", "it could not be written")
  d = self~about(id, b); d["existed"] = .CmJsonBool~false; d["says"] = id "is open."
  return self~ok(d)

::method toolList protected
  v = arg(1, "A"); c = self~context(v); out = .array~new
  do x over self~books(c)
    if x["BOOK"] == .nil then do; d = .directory~new; d["book"] = x["ID"]; d["idea"] = ""; d["state"] = "unreadable"; end
    else d = self~about(x["ID"], x["BOOK"])
    d["written"] = x["WRITTEN"]; out~append(d)
  end
  d = .directory~new; d["books"] = out
  return self~ok(d)

::method toolShow protected
  v = arg(1, "A"); c = self~context(v); a = self~given("branches.show", v)
  b = self~book(c, a["book"]); if b~isA(.string) then return self~failed(b~word(1), b~subWord(2))
  d = self~about(a["book"], b)
  if self~yes(a["parts"]) then do           -- for a program that draws the tree (BW11)
    p = .array~new
    do x over b~parts
      y = .directory~new; do k over x~allIndexes; y[k~lower] = x[k]; end
      y["depth"] = .CmJsonNum~new(x["DEPTH"]); y["n"] = .CmJsonNum~new(x["N"]); y["kind"] = x["KIND"]~lower; p~append(y)
    end
    d["parts"] = p; d["stale"] = b~stale
  end
  else d["tree"] = b~show(\self~yes(a["all"]))
  d["next"] = b~next["SAYS"]
  if b~chosen \== .nil then d["chosen"] = b~chosen["PLAN"]
  return self~ok(d)

/* a JSON true reaches a tool as the word true (and as 1 from a caller inside) */
::method yes private
  use strict arg x
  if x == .nil then return .false
  return wordPos(x~string~lower, "1 true") > 0

::method toolAdd protected
  v = arg(1, "A"); c = self~context(v); a = self~given("branches.add", v)
  select case a["what"]
    when "plan" then return self~entry(c, a, "PLAN", .array~of(a["text"]))
    when "option" then return self~entry(c, a, "OPTION", .array~of(a["under"], a["step"], a["text"]))
    when "requirement" then return self~entry(c, a, "REQUIREMENT", .array~of(a["under"], a["text"]))
    otherwise return self~entry(c, a, "BLOCK", .array~of(a["under"]~translate(" ", ","), a["text"], a["basis"], a["source"]))
  end

::method toolChange protected
  v = arg(1, "A"); c = self~context(v); a = self~given("branches.change", v); w = a["what"]
  select
    when wordPos(w, "check meet") > 0 then return self~entry(c, a, w, .array~of(a["id"], a["basis"], a["source"]))
    when w == "lift" then return self~entry(c, a, w, .array~of(a["id"], a["basis"], a["source"], a["why"]))
    otherwise return self~entry(c, a, w, .array~of(a["id"], a["why"]))
  end

::method toolChoose protected
  v = arg(1, "A"); c = self~context(v); a = self~given("branches.choose", v)
  return self~entry(c, a, "CHOOSE", .array~of(a["plan"], a["options"]~translate(" ", ",")))

::method toolForget protected
  v = arg(1, "A"); c = self~context(v); a = self~given("branches.forget", v); s = c~store("books"); key = c~account || "|" || a["book"]
  if \self~goodId(a["book"]) then return self~failed("NOT_FOUND", "there is no book" a["book"])
  text = s~get(key); if text == .nil then return self~failed("NOT_FOUND", "there is no book" a["book"])
  b = self~read(c, text)
  if b \== .nil then if \b~idea~caselessEquals(a["idea"]~strip) then return self~failed("INVALID_ARGUMENT", "give the idea of" a["book"] "as it stands in the book")
  if \s~remove(key) then return self~failed("INTERNAL", "it could not be deleted")
  d = .directory~new; d["book"] = a["book"]; d["says"] = a["book"] "is deleted, with its journal."
  return self~ok(d)

/* one entry into one book: done, written, and only then said */
::method entry private
  use strict arg c, a, op, args
  b = self~book(c, a["book"]); if b~isA(.string) then return self~failed(b~word(1), b~subWord(2))
  who = a["agent"]; if who == "" then who = "an agent"
  r = b~do(who, op, args)
  if wordPos(r["CODE"], "OK EXISTS") = 0 then do
    code = "CONFLICT"; if wordPos(r["CODE"], "INVALID TOO_LONG") > 0 then code = "INVALID_ARGUMENT"; if r["CODE"] == "NOT_FOUND" then code = "NOT_FOUND"
    return self~failed(code, r["SAYS"])
  end
  if r["CODE"] == "OK" then do
    if \self~write(c, a["book"], b) then return self~failed("INTERNAL", "it could not be written; nothing was changed")
    x = c~meter("branches.entries", 1)
  end
  d = .directory~new; d["book"] = a["book"]; d["id"] = r["ID"]; d["says"] = r["SAYS"]
  d["existed"] = .CmJsonBool~false; if r["CODE"] == "EXISTS" then d["existed"] = .CmJsonBool~true
  if r["ID"] \== "" then d["state"] = b~stateWords(r["ID"]); d["idea_state"] = self~word(b~state)
  if r["DRAFT"] \== .nil then d["draft"] = self~draft(r["DRAFT"])
  return self~ok(d)
::method draft private
  use strict arg x
  d = .directory~new; d["for"] = x["FOR"]; d["plan"] = x["PLAN"]; d["scope"] = x["SCOPE"]; d["missing"] = x["MISSING"]; d["steps"] = .array~new; d["not_taken"] = .array~new
  do y over x["STEPS"]; z = .directory~new; z["id"] = y["ID"]; z["text"] = y["TEXT"]; z["after"] = y["DEPENDS"]; d["steps"]~append(z); end
  do y over x["NOT_TAKEN"]; z = .directory~new; z["id"] = y["ID"]; z["text"] = y["TEXT"]; z["state"] = self~word(y["STATE"]); z["why"] = y["WHY"]; d["not_taken"]~append(z); end
  return d
/* ---- the store ---- */
::method goodId private
  forward to (.CmBranchShelf)
::method book private                   -- the book, or "CODE words"
  forward to (.CmBranchShelf)
::method books private                  -- all of this account, in their order
  use strict arg c
  out = .array~new; mine = c~account || "|"
  do e over c~store("books")~entries
    if \e["key"]~startsWith(mine) then iterate
    id = e["key"]~substr(mine~length + 1); if \self~goodId(id) then iterate
    x = .directory~new; x["ID"] = id; x["WRITTEN"] = e["written"]; x["BOOK"] = self~read(c, e["value"])
    i = out~items; do while i > 0; if out[i]["ID"]~substr(2) < id~substr(2) then leave; i = i - 1; end
    if i = 0 then out~insert(x, .nil); else out~insert(x, i)
  end
  return out
::method read private
  forward to (.CmBranchShelf)
::method write private
  forward to (.CmBranchShelf)
/* ---- small things ---- */
::method about private
  use strict arg id, b
  d = .directory~new; d["book"] = id; d["idea"] = b~idea; d["state"] = self~word(b~state); d["entries"] = .CmJsonNum~new(b~journal~items)
  return d
::method word private
  use strict arg s
  if s == "DOUBT" then return "in doubt"; if s == "ASIDE" then return "set aside"
  return s~lower
::method given private                  -- every argument as text; what was not given is ""
  use strict arg tool, v
  a = self~toolArgs(tool, v); d = .CmBranchArgs~new
  do k over a~allIndexes
    x = a[k]; if x == .nil then iterate
    if x~isA(.CmJsonBool) then x = x~value; d[k] = x~string
  end
  return d
/* ---- the books in the store: for the tools and for the exports ---- */
::class CmBranchShelf
::method goodId class
  use strict arg id
  return id~length > 1 & id~length < 12 & id~left(1) == "T" & verify(id~substr(2), "0123456789") = 0
::method book class                   -- the book, or "CODE words"
  use strict arg c, id
  if \self~goodId(id) then return "NOT_FOUND there is no book" id
  text = c~store("books")~get(c~account || "|" || id)
  if text == .nil then return "NOT_FOUND there is no book" id
  b = self~read(c, text)
  if b == .nil then return "INTERNAL the book" id "cannot be read. It was not changed"
  return b
::method read class
  use strict arg c, text
  signal on syntax name no
  b = .BranchBook~load(text~makeArray("0a"x), .CmBranchClock~new(c)); b~most = 150
  return b
no:
  e = condition("O")~code                -- its number, not its text: the text can hold words of the book
  x = c~log("a book cannot be read: rc" rc "sigl" sigl condition("C") "error" e)
  return .nil
::method write class
  use strict arg c, id, b
  return c~store("books")~put(c~account || "|" || id, b~lines~makeString("L", "0a"x))
::class CmBranchArgs subclass Directory
::method unknown
  return ""
::method "[]"
  use strict arg k
  if self~hasIndex(k) then return self~at(k)
  return ""
::class CmBranchClock
::method init
  expose c
  use strict arg c
::method now
  expose c
  return c~now
