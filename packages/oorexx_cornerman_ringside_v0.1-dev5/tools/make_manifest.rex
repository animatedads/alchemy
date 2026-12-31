/* make_manifest.rex FOLDER - cornerman.plugin.json of Ringside, from the one list in RpTools.cls (RP10).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 30 December 2026, after the Brand plugin's. */
parse arg folder .
files = .array~of("RpSurface.cls", "RpTools.cls", "RsWriter.cls", "RsView.cls", "RsBook.cls", "RsPrint.cls", "RsSpeech.cls")
say '{ "schema": "cornerman.plugin/1",'; say ' "id": "ringside",'; say ' "version": "'.RpTools~module_version'",'; say ' "title": "Ringside",'
say ' "summary": "A manual that is written by doing it: your LLM uses the product, a web site in the browser or a system in a Steel Cage; every step is written only when it was done, and the whole is done again before it is printed.",'
say ' "credits": {"architect": "Tom Dyer", "coder": "Claude (Fable 5.2); the desk oorexx_ringside by Claude (Opus 5.6 and Fable 5.2); the browser by Muse and Claude", "lane": "ringside"},'
f = ""; do n over files; f = f', {"path": "'n'", "sha256": "'.SHA256~new(text(folder"/"n))~digest~lower'"}'; end
say ' "package": {"files": ['f~substr(3)'], "main": "RpSurface.cls"},'; say ' "surface": "RpSurface",'; say ' "placement": "CORE_MI",'
u = ""; do n over .RpTools~USES~makeArray(" "); u = u', "'n'"'; end
say ' "requires": {"core": ">=0.1-dev45", "tools_optional": ['u~substr(3)']},'
say ' "scopes": {"ringside.read": "READONLY", "ringside.write": "USER"},'; say ' "data": {"stores": [{"name": "books", "residency": "ZONED"}]},'; say ' "meters": ["ringside.checks"],'
say ' "tools": ['; l = .RpTools~lines
do i = 1 to l~items
  parse value l[i] with n "|" scope "|" title "|" fields "|" about; p = ""; need = ""
  do w over fields~makeArray(" "); parse var w k ":" most; low = 0; if k~right(1) == "*" then do; k = k~left(k~length - 1); need = need', "'k'"'; low = 1; end; p = p', "'k'": {"type": "string", "minLength": 'low', "maxLength": 'most'}'; end      /* dev2: a field that may be left out may be empty: type with an empty value is how a password is typed */
  say '  {"name": "ringside.'n'", "title": "'title'", "description": "'about'",'
  say '   "inputSchema": {"type": "object", "properties": {'p~substr(3)'}, "required": ['need~substr(3)'], "additionalProperties": false},'
  say '   "method": "TOOL_'n~upper'", "scope": "ringside.'scope'", "effect": "'word("WRITE READ", 1 + (scope == "read"))'", "idempotent": 'word("false true", 1 + (scope == "read"))copies(', "content": "UNTRUSTED"', n \== "guide")'}'copies(",", i < l~items)
end
say ' ]'; say '}'; exit 0
text: procedure; parse arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
::requires "RpTools.cls"
::requires "crypto.cls"
