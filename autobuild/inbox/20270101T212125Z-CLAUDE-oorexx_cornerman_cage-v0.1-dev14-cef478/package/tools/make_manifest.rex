/* make_manifest.rex FOLDER [surface] - cornerman.plugin.json from CageTools, or the surface's list of methods.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * One place says what a tool takes and what it is for: CageTools in src/CageService.cls. */
parse arg folder what .; if what == "surface" then do; do n over .CageTools~names; say "::method tool_"n "protected; return self~carry("""n""", arg(1, ""A""))"; end; exit 0; end
q = '"'; files = .array~of("CageSurface.cls", "cage.html", "cage.css", "cage.js"); say '{ "schema": "cornerman.plugin/1",'; say ' "id": "cage",'; say ' "version": "'.CageManifest~version(folder)'",'; say ' "title": "Steel Cage",'
say ' "summary": "Draw a network of emulated machines (Cisco switches, AS/400, Linux, Windows, Mac, Active Directory, a cloud), switch it on, work at every machine, break it and wind it back. It is sealed: it has no way to any real network.",'
say ' "credits": {"architect": "Tom Dyer", "coder": "Claude (Opus 5.6); switch and cloud Muse; computers Claude (Fable 5.2); terminals ChatGPT", "lane": "steel-cage"},'
f = ""; do n over files; f = f', {"path": "'n'", "sha256": "'.CageManifest~sha(folder"/"n)'"}'; end; say ' "package": {"files": ['f~substr(3)'], "main": "CageSurface.cls"},'; say ' "surface": "CageSurface",'; say ' "placement": "OWN_MI",'; say ' "requires": {"core": ">=0.1-dev43"},'
say ' "scopes": {"cage.read": "READONLY", "cage.use": "USER"},'; say ' "data": {"stores": [{"name": "designs", "residency": "ZONED"}]},'; say ' "meters": ["cage.starts", "cage.steps"],'; t = ""; do n over .CageTools~names; t = t', "cage.'n'"'; end; say ' "page": {"html": "cage.html", "files": ["cage.css", "cage.js"], "tools": ['t~substr(3)']},'
say ' "tools": ['; names = .CageTools~names; do i = 1 to names~items; call tool names[i]; say word("}, }", 1 + (i = names~items)); end; say ' ]'; say '}'; exit 0
tool: parse arg n; parse value .CageTools~lineOf(n) with . effect title " ; " .; say '  {"name": "cage.'n'", "title": "'title'", "description": "'.CageManifest~about(n, title)'",'; p = ""; need = ""
  do s over .CageTools~specs(n); if s[5] == "*" then need = need', "'s[1]'"'; k = '"type": "string", "maxLength": 's[4]; if s[2] == "int" then k = '"type": "integer", "minimum": 's[3]', "maximum": 's[4]; if s[2] == "yes" then k = '"type": "boolean"'; p = p', "'s[1]'": {'k', "description": "'s[6]~changeStr("\", "\\")~changeStr(q, "\"q)'"}'; end
  say '   "inputSchema": {"type": "object", "properties": {'p~substr(3)'}, "required": ['need~substr(3)'], "additionalProperties": false},'; say '   "method": "TOOL_'n~upper'", "scope": "cage.'word("use read", 1 + (effect == "READ"))'", "effect": "'effect'",' word('"content":"UNTRUSTED",', 1)
  say '   "idempotent":' word("false true", 1 + (wordPos(n, "open place type key web break rewind undo delete stop remove unwire start test play keep") = 0)); return
::class CageManifest
::method text class; use strict arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
::method version class; use strict arg d; parse value self~text(d"/CageSurface.cls") with 'module_version class; return "' v '"'; return v
::method sha class; use strict arg f; return .SHA256~new(self~text(f))~digest~lower
::method about class                       /* what an LLM needs beyond the title */
  use strict arg n, title; d = .directory~new
  d["kinds"] = "Every machine that can be placed, with its console, its choices of system, whether it can be a pair, and what to try first. Call this first."
  d["open"] = "Begin a new network, empty, from an example, or from the text of a model. The answer has its id. An example is the quickest way to see how a model looks: read gives its text."
  d["read"] = "The whole network: things with addresses and VLANs, cables with their names and ports, problems (stops true: it cannot start), and its text."
  d["place"] = "Place a machine. Its name, a free address and a cable to the nearest switch are found for you. Place a switch first. With pair, two of a kind are placed at two switches where there are two, and an AS/400 pair becomes a PowerHA cluster with a shared address."
  d["wire"] = "Draw a cable from a machine to a switch, or between two switches. A machine has one cable; a new one replaces it."
  d["write"] = "Replace the network by the text of a model. It is read as a whole or refused as a whole, with the line that is wrong."
  d["start"] = "Switch the network on. It runs in a process of its own, sealed from every real network. It takes 5 to 15 seconds; ask state until it says UP or FAILED with the reason. Changes of the drawing count at the next start."
  d["state"] = "OFF, STARTING, UP, FAILED with why, or STOPPED when nobody used it for a while. When UP: which machines are off, which cables are cut, which terminal is connected to what, and the last steps."
  d["type"] = "Type lines at a machine and get what it shows. It is an emulator: what it does not model it says so, and never pretends."
  d["screen"] = "The screen of a terminal as rows of text and its input fields with row, col, length and hidden. With connect it calls an AS/400 first. Sign on as QSECOFR with the password SESAME."
  d["key"] = "Fill in fields of the screen and press a key. Take row and col of the fields from screen or from the last answer."
  d["web"] = "A PC with a web browser in the network: open a page, type into its fields, press. Every AS/400 has its administration pages at port 2001 (sign on as QSECOFR with the password SESAME): jobs, output, users, files, SQL, a command line, and HTTP servers of your own. The answer has the page as text, and what can be used on it with numbers. The browser reaches only this network, over its cables."
  d["break"] = "Cut or mend a cable, take the power from a machine or give it back, or make a cable bad. Use it to see what a design does when something fails."
  d["rewind"] = "Undo the last steps that were done in the running network, or all of them. The network is built again and the steps before are repeated."
  d["pair"] = "Make two AS/400 of one VLAN a PowerHA pair: a mirrored library SHOPHA and an address that goes with the primary system. In the running network a switchover is CHGCRGPRI SHOPCLU SHOPCRG at the primary."
  d["check"] = "Write a check: what is typed at a machine, and a text that the answer must hold. Write the checks first, then build until they pass. The same name changes a check."
  d["sheet"] = "Write the call, the setup or the faults of a match as a whole. Setup is done at every switching on, so what it builds is always there."
  d["test"] = "Run the checks in the running network. For each: passed, failed or skipped, what was typed, what was expected and what came. When more is true, call again with from as next says."
  d["keep"] = "Make setup of what was typed at machines since the network was switched on, so that it is built again each time. Without it, all that was built is gone when the network is switched off. Call it with look first to see the numbers."
  d["play"] = "Begin the match of the test sheet: the network goes back to its start, all must be well, then something breaks. Read the call, find out what is wrong, mend it, and run test. Nothing tells you the faults. An example with a match: open from 3am or blackout."
  if d[n] == .nil then return title"."; return d[n]
::requires "CageService.cls"
::requires "crypto.cls"
