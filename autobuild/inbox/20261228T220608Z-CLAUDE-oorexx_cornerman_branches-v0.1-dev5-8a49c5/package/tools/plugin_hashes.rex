/* plugin_hashes.rex -- writes the sha256 of each pinned file into cornerman.plugin.json. rexx tools/plugin_hashes.rex [CHECK]
 * CHECK writes nothing and ends with 1 when one differs. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
parse source . . me; here = filespec("location", me) || "../"; f = here"cornerman.plugin.json"; check = arg(1)~upper~strip == "CHECK"
s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; bad = 0; p = 1
do forever
  i = t~pos('"path": "', p); if i = 0 then leave
  name = t~substr(i + 9)~makeArray('"')[1]; j = t~pos('"sha256": "', i); old = t~substr(j + 11, 64); p = j
  o = .array~new; address system "sha256sum '"here || name"'" with output using (o); new = o[1]~word(1)
  if new \== old then do; bad = bad + 1; say name "differs"; t = t~overlay(new, j + 11); end
end
if check then exit bad > 0
if bad > 0 then do; s = .stream~new(f); s~open("write replace"); s~charOut(t); s~close; say "written"; end
