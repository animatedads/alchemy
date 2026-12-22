/* simplify.rex -- rewrite a text file by controlled-English rules.
 *  Usage: rexx bin/simplify.rex FILE [words=FILE] [answers=FILE] [text]
 *    words    your own word list (WordList.cls says how to write one)
 *    answers  one a line: term|answer
 *    text     only the rewritten text, no report
 *  The text goes to the screen; FILE is not changed.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22. */
parse arg file opts
if file == "" then do; say "usage: rexx bin/simplify.rex FILE [words=FILE] [answers=FILE] [text]"; exit 2; end
words = ""; answers = ""; only = .false
do o over opts~makeArray(" ")
  parse var o k "=" v
  select; when k == "words" then words = v; when k == "answers" then answers = v; when k == "text" then only = .true; otherwise nop; end
end
logging = .TechEnglishLogging~new; log = logging~loggerFor(.TechEnglishRun~new, "RUN")
s = .stream~new(file); if s~open("read") \== "READY:" then do; log~log(.Log~ERROR, "cannot read" file); exit 2; end
text = s~charIn(1, s~chars); s~close
dict = .nil; if words \== "" then dict = .WordList~new(words)
resp = .directory~new
if answers \== "" then do line over .stream~new(answers)~arrayIn; parse var line t "|" a; if t \== "" then resp[t~strip~lower] = a~strip; end
r = .TechEnglish~new(dict)~work(text, resp)
say r["text"]
if \only then do
  say; say "CHANGED"
  do e over r["edits"]; mark = ""; if \e["applied"] then mark = "(suggested only: a safety text) "; say "  " || e["rule"]~left(6) mark || e["before"] "=>" e["after"]; end
  say; say "ASK THE AUTHOR"
  do q over r["clarify"]; say "  " || q["term"] || ":" q["question"]; do c over q["choices"]; say "       " c["key"]~left(12) c["text"]; end; say "        in:" q["sentence"]; end
  say; say "STILL TO DO"
  do f over r["findings"]; say "  " || f["rule"]~left(6) f["said"] "--" f["why"] "(" || f["sure"] || ")"; end
  say; do n over r["not_checked"]; say "NOT CHECKED:" n; end
  say r["notice"]
end
log~log(.Log~INFO, r["edits"]~items "edits," r["clarify"]~items "questions," r["findings"]~items "findings left"); logging~close
exit 0
::requires "TechEnglish.cls"
::requires "WordList.cls"
::requires "TechEnglishLog.cls"
::class TechEnglishRun public
::constant module_version "0.1"
::constant module_lastChanged "2026-12-22"
