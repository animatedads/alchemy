/* clients.rex -- puts the files of clients/ into RulesClients.cls, so that the
 *  plugin can hand them out without reading a disk.
 *  rexx bin/clients.rex [check]    from the package directory
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse arg mode
nl = "0A"x; q = '"'; t = .array~new
t~append("/* RulesClients.cls -- the files that go beside pasted code. MADE BY bin/clients.rex")
t~append(" *  from clients/: change them there, then run it again.")
t~append(" *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */")
t~append("::class RulesClients public")
t~append('::constant module_version "0.1-dev13"')
t~append('::constant module_lastChanged "2026-12-24"')
t~append("/* one file: name and text */")
t~append("::method file class")
t~append("  use strict arg name")
t~append("  d = .directory~new; d['name'] = name; d['text'] = .resources[name~upper]~makeString('L', '0A'x) || '0A'x; return d")
do f over .array~of("cornerman_rules.py", "decide.cls", "decide.js")
  t~append("::resource" q || f || q "end" q || "::ENDOFCLIENT" || q); t~append(text("clients/" || f)~strip("T", nl)); t~append("::ENDOFCLIENT")
end
new = t~makeString("L", nl) || nl; old = ""; if .File~new("RulesClients.cls")~exists then old = text("RulesClients.cls")
if mode == "check" then do; if new == old then say "RulesClients.cls has the files of clients/"; else say "RulesClients.cls is stale: run bin/clients.rex"; exit new \== old; end
if new \== old then do; s = .stream~new("RulesClients.cls"); s~open("write replace"); s~charOut(new); s~close; end
say "RulesClients.cls:" new~length "bytes"
exit 0
text: procedure
  parse arg f; s = .stream~new(f); s~open("read"); x = s~charIn(1, s~chars); s~close; return x
