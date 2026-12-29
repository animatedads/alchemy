/* DeskSearches.cls -- Cornerman desktop: did the agent put its own figure into a search? (SG01-SG10, REQ-00015801)
 * A model may guess a figure, search with it, and then cite a real page that only repeats it. This app sees what the person
 * said and, in order, every search, page and file of the agent, so it can say which figure nobody had given it.
 * It is a flag and no block. Nothing is sent, and nothing goes into the log.
 * Figures are read and compared by SearchFigures, of oorexx_browser (browser chat), used as it is.
 * Subject and architecture: Tom Dyer. Proposal: Cornerman chat, REQ-00015677. Code: Claude (Opus 5.6), 27 Dec 2026. */
::class DeskSearches public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-29"
::constant MOST_SHOWN 8
::constant MOST_TEXT 2000000             -- of one answer of a tool; a longer one is read to there
::constant WRITTEN "branches tasks opinion hold decisions"       -- servers that say back what the agent wrote itself
::method init
  expose given brought written open asked links typed blind
  use strict arg said = (.array~new)     -- the person's own words, and figures that an earlier turn was given
  given = .stringTable~new; brought = .stringTable~new; written = .stringTable~new; open = .stringTable~new
  links = .stringTable~new; asked = .array~new; typed = .array~new; blind = 0
  self~wasGiven(date("N")); do t over said; self~wasGiven(t); end
/* one line of the agent's stream. A line that is not in order says nothing. */
::method line unguarded
  use strict arg line
  if line~left(1) \== "{" then return
  signal on syntax name no
  d = .JSON~new~fromJSON(line)
  if \d~isA(.directory) then return
  select case d["type"]~string
    when "assistant" then do x over self~itemsOf(d["message"]); if x["type"]~string == "tool_use" then self~asks(x["id"]~string, x["name"]~string, x["input"]); end
    when "user" then do x over self~itemsOf(d["message"]); if x["type"]~string == "tool_result" then self~answers(x["tool_use_id"]~string, x["content"]); end
    when "tool_use" then if d["tool_name"]~string == "google_web_search" then self~noteBlind(.directory~new~~put("UNSEEN", "KIND"))       -- Gemini CLI has a search of its own
    when "tool_result" then self~wasGiven(self~textOf(d, "output"))
    when "item.started", "item.completed" then do
      x = d["item"]; if \x~isA(.directory) then return
      id = x["id"]~string; over = d["type"]~string == "item.completed"
      select case x["type"]~string
        when "mcp_tool_call" then do
          self~asks(id, "mcp__" || x["server"] || "__" || x["tool"], x["arguments"])
          if over then if x["result"]~isA(.directory) then do
            r = x["result"]; if r["structured_content"]~isA(.directory) then self~answers(id, r["structured_content"]); else self~answers(id, r["content"])
          end
        end
        when "command_execution" then if over then self~wasGiven(x["aggregated_output"]~string)
        when "web_search" then if over then self~noteBlind(.directory~new~~put("UNSEEN", "KIND"))       -- its maker ran it: what came back is not in the stream (SG08)
        otherwise nop
      end
    end
    otherwise nop
  end
no:
  .DeskFault~announce("DeskSearches~line", rc, sigl, condition("O"), condition("D"))
  return
::method noteBlind private unguarded
  expose asked blind
  use strict arg s
  blind = 1; s["OWN"] = .array~new; s["WORDS"] = ""; s["JUDGED"] = 0; asked~append(s)
/* a call of a tool: its searches are judged now, before anything comes back (SG04; two calls at once do not clear each other) */
::method asks private unguarded
  expose open links typed
  use strict arg id, name, input
  if open~hasIndex(id) then return
  parse value name with "mcp__" server "__" tool
  c = .directory~new; c["SERVER"] = server; c["TOOL"] = tool; c["NAME"] = name; c["SEARCHES"] = .array~new; open[id] = c
  if \input~isA(.directory) then return
  if server \== "browser" then do
    if self~WRITTEN~wordPos(server) > 0 then do x over self~textsIn(input); self~wrote(x); end
    return
  end
  url = self~textOf(input, "url"); if url \== "" then if \links~hasIndex(url) then self~search(c, "ADDRESS", .SearchRecord~wordsOf(url))
  self~search(c, "LOOK", self~textOf(input, "show"))
  if tool~translate("_", ".") == "browser_type" then do
    s = self~search(c, "FIELD", self~textOf(input, "text"))
    if s \== .nil then do; s["COUNTS"] = 0; typed~append(s); end        -- a search only when a page then answers to it: a form may hold data
  end
::method search private unguarded
  expose given brought asked blind
  use strict arg c, kind, words
  words = .CleanText~clean(words)~translate(" ", "0a0d09"x)~space; if words == "" then return .nil
  s = .directory~new; s["KIND"] = kind; s["WORDS"] = words; s["COUNTS"] = 1; s["JUDGED"] = \blind; own = .array~new
  if \blind then do f over .SearchFigures~of(words)
    if f["kind"] == "year" then iterate
    if \brought~hasIndex(f["key"]) then if .SearchFigures~stands(f, given) then iterate      -- given first, by somebody else
    brought[f["key"]] = f["text"]; own~append(f)       -- a page that says it back later does not clear it (SG03)
  end
  s["OWN"] = own; asked~append(s); c["SEARCHES"]~append(s)
  return s
/* the answer of a tool */
::method answers private unguarded
  expose open links typed written
  use strict arg id, content
  c = open[id]; if c == .nil then c = .directory~new~~put("", "SERVER")~~put("", "NAME")
  if c["SERVER"] == "browser" then do
    a = content; if \a~isA(.directory) then a = self~jsonOf(content); if a == .nil then return
    if wordPos(a["code"]~string, "OK NEEDS_APPROVAL FAILED") = 0 then do; do s over c["SEARCHES"]; s["COUNTS"] = 0; if typed~hasItem(s) then typed~delete(typed~index(s)); end; return; end     -- refused: nothing was searched
    p = a["page"]; at = ""
    if p~isA(.directory) then do
      self~wasGiven(self~textOf(p, "title")); at = self~textOf(p, "url")
      w = .SearchRecord~wordsOf(at)
      if w \== "" then do i = typed~items to 1 by -1; if w~space~pos(typed[i]["WORDS"]) > 0 then do; typed[i]["COUNTS"] = 1; typed~delete(i); end; end
    end
    b = .mutableBuffer~new
    do l over self~textOf(a, "screen")~makeArray("0a"x); b~append(l~substr(l~pos(": ") + 1), "0a"x); end        -- without our line numbers
    if a["elements"]~isA(.array) then do e over a["elements"]
      if \e~isA(.directory) then iterate
      b~append(self~textOf(e, "label"), "0a"x); u = self~textOf(e, "to"); if u \== "" & links~items < 20000 then links[u] = 1
    end
    self~wasGiven(b~string); return
  end
  back = self~WRITTEN~wordPos(c["SERVER"]) > 0; numbered = c["NAME"] == "Read"
  l = content; if \l~isA(.array) then l = .array~of(l)
  do x over l
    if x~isA(.directory) then if x["text"] \== .nil & \back then x = x["text"]; else x = self~textsIn(x)~makeString("L", "0a"x)
    if x == .nil then iterate
    x = x~string
    if numbered then do; b = .mutableBuffer~new; do y over x~makeArray("0a"x); b~append(afterNumber(y), "0a"x); end; x = b~string; end
    self~wasGiven(x, back)
  end
/* a figure stood in this. back: it may be the agent's own note, said back */
::method wasGiven private unguarded
  expose given written
  use strict arg text, back = .false
  do f over .SearchFigures~of(text~string~left(min(text~string~length, self~MOST_TEXT)))
    if back then if written~hasIndex(f["key"]) then iterate
    .SearchFigures~put(f, given)
  end
::method wrote private unguarded
  expose given written
  use strict arg text
  do f over .SearchFigures~of(text); if \.SearchFigures~stands(f, given) then written[f["key"]] = 1; end
/* what is kept of a turn: "" when nothing was searched. First line: searches, with a figure of its own, not judged, not shown.
   Then one line for each that is shown: kind, IN when the figure is in the answer too, the figures, the words */
::method report unguarded
  expose asked
  use strict arg answer = ""
  in = .stringTable~new; do f over .SearchFigures~of(answer); in[f["key"]] = 1; end
  all = 0; with = 0; dark = 0; first = .array~new; then_ = .array~new
  do s over asked
    if s["COUNTS"] == 0 then iterate
    all = all + 1; if \s["JUDGED"] then do; dark = dark + 1; iterate; end
    if s["OWN"]~items = 0 then iterate
    with = with + 1; o = ""; hit = "OUT"
    do f over s["OWN"]; if o \== "" then o = o || ", "; o = o || f["text"]; if in~hasIndex(f["key"]) then hit = "IN"; end
    w = s["WORDS"]; if w~length > 160 then w = .SearchRecord~cut(w, 160)
    row = s["KIND"] || "09"x || hit || "09"x || o || "09"x || w; if hit == "IN" then first~append(row); else then_~append(row)
  end
  if all = 0 then return ""
  first~appendAll(then_); out = all with dark max(0, first~items - self~MOST_SHOWN)
  do i = 1 to min(first~items, self~MOST_SHOWN); out = out || "0a"x || first[i]; end
  return out
/* the figures of an answer that the agent had been given: the next turn may search with them (SG05) */
::method known unguarded
  expose given brought
  use strict arg answer
  o = .array~new
  do f over .SearchFigures~of(answer)
    if brought~hasIndex(f["key"]) then iterate
    if o~items < 200 then if .SearchFigures~stands(f, given) then if \o~hasItem(f["text"]) then o~append(f["text"])
  end
  return o~makeString("L", "0a"x)
::method itemsOf private unguarded
  use strict arg m
  o = .array~new
  if m~isA(.directory) then if m["content"]~isA(.array) then do x over m["content"]; if x~isA(.directory) then o~append(x); end
  return o
::method textOf private unguarded
  use strict arg d, name
  v = d[name]; if v == .nil then return ""
  if v~isA(.directory) | v~isA(.array) then return ""
  return v~string
::method textsIn private unguarded       -- every text in it, however deep; a text that is JSON itself is opened
  use strict arg v, deep = 0
  o = .array~new; if v == .nil | deep > 12 then return o
  if v~isA(.directory) then do k over v~allIndexes; o~appendAll(self~textsIn(v[k], deep + 1)); end
  else if v~isA(.array) then do x over v; o~appendAll(self~textsIn(x, deep + 1)); end
  else o~append(v~string)
  return o
::method jsonOf private unguarded        -- the answer itself, after the core's own warning
  use strict arg c
  if \c~isA(.array) then c = .array~of(c)
  do x over c
    if x~isA(.directory) then x = x["text"]; if x == .nil then iterate
    x = x~string; if x~left(1) \== "{" then iterate
    j = self~parsed(x); if j \== .nil then return j
  end
  return .nil
::method parsed private unguarded
  use strict arg text
  signal on syntax name no
  j = .JSON~new~fromJSON(text); if j~isA(.directory) then return j
no:
  .DeskFault~announce("DeskSearches~parsed", rc, sigl, condition("O"), condition("D"))
  return .nil
::routine afterNumber                    -- a line of a file, without the number that Claude Code puts before it
  use strict arg l
  t = l~strip("L"); n = t~verify("0123456789"); if n < 2 then return l
  if t~substr(n, 1) == "09"x then return t~substr(n + 1)
  if t~substr(n, 3) == "e28692"x then return t~substr(n + 3)
  return l
::requires "DeskFault.cls"
::requires "json.cls"
::requires "SearchRecord.cls"
