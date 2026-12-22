/* dump.rex -- one sentence a line in; what SLAM finds and writes, as
 *  tab-separated lines, for comparison with another parser.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22. */
parse arg f
g=.TechEnglish~new; s=.stream~new(f); s~open("read"); n=0; tab="09"x
do line over s~arrayIn
  n=n+1; r=g~work(line); a=""
  do e over r["findings"]; if wordpos(e["rule"],"3.2 3.5 3.6 5.3")>0 then a=a || tab || e["rule"] || ":" || e["said"]; end
  ed=""; do e over r["edits"]; ed=ed || tab || "E" || e["rule"] || ":" || e["before"] || "=>" || e["after"]; end
  say n || a || ed || tab || "T:" || r["text"]
end
::requires "TechEnglish.cls"
::class DumpRun public
::constant module_version "0.1"
::constant module_lastChanged "2026-12-22"
