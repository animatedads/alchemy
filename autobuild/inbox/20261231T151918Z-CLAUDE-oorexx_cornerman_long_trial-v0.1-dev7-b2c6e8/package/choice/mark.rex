/* mark.rex -- rexx choice/mark.rex FOLDER     The first tool that was called for each task, against the one that is right. RIGHT; WORDS (it first
 *  asked for the words of the right plugin); PLUGIN (another tool of the right plugin); WRONG (another plugin); NONE (no tool). A task with
 *  no answer is counted as MISSING. Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. */
parse arg folder .; parse source . . me; here = filespec("location", me)
kinds = "RIGHT WORDS PLUGIN WRONG NONE MISSING"; n. = 0
do z over .stream~new(here"tasks.txt")~makeArray
  parse var z id "|" right "|" . "|" .
  got = "-"; s = .stream~new(folder"/"id".ans")
  if s~query("exists") == "" then k = "MISSING"
  else do
    s~open("read"); d = .json~new~fromJson(s~charIn(1, s~chars)); s~close
    do c over d["content"]; if c["type"] == "tool_use" then do; got = c["name"]; leave; end; end
    want = right~changeStr(".", "_"); parse var right plugin "." .
    select
      when got == "-" then k = "NONE"
      when got == want then k = "RIGHT"
      when got == plugin"_words" then k = "WORDS"
      when got~pos(plugin"_") = 1 then k = "PLUGIN"
      otherwise k = "WRONG"
    end
  end
  n.k = n.k + 1; say id left(k, 7) "wanted" right "got" got
end
t = "CHOICE:"; do k over kinds~makeArray(" "); t = t k n.k; end; say t
::requires "json.cls"
