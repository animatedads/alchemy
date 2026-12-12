/* gw21_check.rex -- GW21: the CORNERMAN service's code holds no recovery logic and runs no shell.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 12 Dec 2026.
 * Usage: rexx gw21_check.rex FILE ...   Comments are removed first: a comment may say what the code does not do.
 * Prints "PASS GW21 <file>" or "FAIL GW21 <file>: <word>" per file; exit 1 on any failure. */
parse arg files
bad = 0
do f over files~makeArray(" ")
  if f = "" then iterate
  s = .stream~new(f)
  text = s~charIn(1, s~chars)
  s~close
  code = ""
  do while text~pos("/*") > 0
    parse var text head "/*" . "*/" text
    code = code || head
  end
  code = (code || text)~lower
  found = ""
  do w over .array~of("retry", "checkpoint", "failover", "takeover", "recover", "address ")
    if code~pos(w) > 0 then found = found w~strip
  end
  if found == "" then say "PASS GW21" filespec("N", f)
  else do; say "FAIL GW21" filespec("N", f)":" found~strip; bad = 1; end
end
exit bad
