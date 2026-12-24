/* manifest.rex -- puts the sha256 of each plugin file into cornerman.plugin.json.
 *  rexx bin/manifest.rex [check]    from the package directory
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg mode
f = "cornerman.plugin.json"; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close
m = .json~new~fromJson(t); new = t; stale = ""
do x over m["package"]["files"]
  a = .array~new; address system "sha256sum" x["path"] with output using (a); h = a[1]~word(1)
  if h \== x["sha256"]~string then do; stale = stale x["path"]; old = x["sha256"]~string; if old~length \= 64 | old~verify("0123456789abcdef") > 0 then do; say "the sha256 of" x["path"] "is not a digest:" old || ". Put 64 zeros and one more run"; exit 1; end
    /* only behind its own path: a digest in place of a word in a text went unseen for four releases */
    at = new~pos('"' || x["path"] || '"'); at = new~pos(old, at); if at = 0 then do; say "cannot find the sha256 of" x["path"]; exit 1; end; new = new~overlay(h, at); end
end
n = 0; do forever; n = new~pos(" ", n + 1); if n = 0 then leave; w = new~substr(n + 1, 64); if w~length = 64 & w~verify("0123456789abcdef") = 0 then do; say "a digest stands in a text:" new~substr(max(1, n - 40), 120); exit 1; end; end
if mode == "check" then do; if stale == "" then say "manifest agrees with" m["package"]["files"]~items "files"; else say "manifest is stale:" stale; exit stale \== ""; end
if stale \== "" then do; s = .stream~new(f); s~open("write replace"); s~charOut(new); s~close; end
say "updated:" stale
::requires "json.cls"
