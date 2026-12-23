/* manifest.rex -- puts the sha256 of each plugin file into cornerman.plugin.json.
 *  rexx bin/manifest.rex [check]    from the package directory
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg mode
f = "cornerman.plugin.json"; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close
m = .json~new~fromJson(t); new = t; stale = ""
do x over m["package"]["files"]
  a = .array~new; address system "sha256sum" x["path"] with output using (a); h = a[1]~word(1)
  if h \== x["sha256"]~string then do; stale = stale x["path"]; new = new~changeStr(x["sha256"]~string, h); end
end
if mode == "check" then do; if stale == "" then say "manifest agrees with" m["package"]["files"]~items "files"; else say "manifest is stale:" stale; exit stale \== ""; end
if stale \== "" then do; s = .stream~new(f); s~open("write replace"); s~charOut(new); s~close; end
say "updated:" stale
::requires "json.cls"
