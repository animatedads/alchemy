/* make_manifest.rex FOLDER [surface] - cornerman.plugin.json from BrandTools, or the surface's list of methods.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), after the cage builder's (Claude (Opus 5.6)).  One place says what a tool takes: BrandTools in src/BrandService.cls. */
parse arg folder what .; if what == "surface" then do; do n over .BrandTools~names; say "::method tool_"n "protected; return self~carry("""n""", arg(1, ""A""))"; end; exit 0; end
q = '"'; files = .array~of("BrandSurface.cls", "brand.html", "brand.css", "brand.js"); parse value text(folder"/BrandSurface.cls") with 'module_version class; return "' v '"'
say '{ "schema": "cornerman.plugin/1",'; say ' "id": "brand",'; say ' "version": "'v'",'; say ' "title": "Brand",'
say ' "summary": "Keep a brand as a book: its promise, its voice, the claims that may be said with their evidence, and its stories. An LLM asks for a brief before it writes and has its text checked after. Only a person approves a claim.",'
say ' "credits": {"architect": "Tom Dyer", "coder": "Claude (Fable 5.2); the evidence engine Brand Interaction Effect is by ChatGPT", "lane": "brand-book"},'
f = ""; do n over files; f = f', {"path": "'n'", "sha256": "'.SHA256~new(text(folder"/"n))~digest~lower'"}'; end; say ' "package": {"files": ['f~substr(3)'], "main": "BrandSurface.cls"},'; say ' "surface": "BrandSurface",'; say ' "placement": "OWN_MI",'; say ' "requires": {"core": ">=0.1-dev43"},'
say ' "scopes": {"brand.read": "READONLY", "brand.use": "USER"},'; say ' "approvals": {"scope": "brand.use", "list": "listWaiting", "answer": "takeAnswer"},'; say ' "data": {"stores": [{"name": "brands", "residency": "ZONED"}]},'; say ' "meters": ["brand.briefs", "brand.checks"],'
t = ""; do n over .BrandTools~names; t = t', "brand.'n'"'; end; say ' "page": {"html": "brand.html", "files": ["brand.css", "brand.js"], "tools": ['t~substr(3)']},'
say ' "tools": ['; names = .BrandTools~names; do i = 1 to names~items; call tool names[i]; say word("}, }", 1 + (i = names~items)); end; say ' ]'; say '}'; exit 0
tool: parse arg n; effect = .BrandTools~effectOf(n); title = .BrandTools~titleOf(n); say '  {"name": "brand.'n'", "title": "'title'", "description": "'about(n, title)'",'; p = ""; need = ""
  do s over .BrandTools~specs(n); if s[5] == "*" then need = need', "'s[1]'"'; k = '"type": "string", "maxLength": 's[4]; if s[2] == "int" then k = '"type": "integer", "minimum": 's[3]', "maximum": 's[4]; if s[2] == "yes" then k = '"type": "boolean"'; p = p', "'s[1]'": {'k', "description": "'s[6]~changeStr("\", "\\")~changeStr(q, "\"q)'"}'; end
  say '   "inputSchema": {"type": "object", "properties": {'p~substr(3)'}, "required": ['need~substr(3)'], "additionalProperties": false},'; say '   "method": "TOOL_'n~upper'", "scope": "brand.'word("use read", 1 + (effect == "READ"))'", "effect": "'effect'", "content":"UNTRUSTED",'
  say '   "idempotent":' word("false true", 1 + (wordPos(n, "open told delete claim story") = 0)); return
about: procedure; parse arg n, title; d = .directory~new
  d["guide"] = "Call this first. It says what a brand is here, the order of the calls for writing and for building, and lists the brands of this account."
  d["open"] = "Begin a brand with a name and a promise, or from the example bikes, or from the text of a whole book. Claims in a book that is brought in are drafts, whatever the book says."
  d["read"] = "The whole book: voice, words, channels, claims with their state (DRAFT, APPROVED, REFUSED, WITHDRAWN) and whether they may be said now, stories, the occasions there are, what is wrong with the book, and its text."
  d["claim"] = "Propose a claim with its evidence, change one, or withdraw one. A new or changed claim is a DRAFT: only a person can approve it, on Cornerman's page for approvals. Give marks: the few words by which a text is known to say it."
  d["story"] = "A story is told on an occasion. Its beats are the points in their order, not the finished text. With a channel, country or language it is only for that."
  d["brief"] = "Ask this before you write. It gives the voice, the story for the occasion with its beats, the claims that may be said here and now with their exact text, what must not be said and why, and the limits of the channel. Then write the text yourself."
  d["check"] = "Ask this after you have written. It finds words the brand never uses, words with a better one, claims that may not be said here, figures and promises that no claim covers, a text too long, a line that is missing. Each finding has the words and their place. It knows words, not meanings."
  d["told"] = "When you know what came of a text, say which story it told and whether the reader did what was asked. It only counts."
  d["effect"] = "One story against the others of its occasion: counts, rates, and the judgement of the evidence engine. With few tellings it says that it is too early. It never says that a story caused anything."
  if d[n] == .nil then return title"."; return d[n]
text: procedure; parse arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
::requires "BrandService.cls"
::requires "crypto.cls"
